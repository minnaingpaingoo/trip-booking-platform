import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/booking_model.dart';
import '../models/trip_date_model.dart';
import '../services/cloudinary_storage_service.dart';
import '../services/firestore_catalog_service.dart';

/// Thrown when one or more Express Coach seats selected by a customer were
/// booked or blocked by someone else before the transaction committed.
class SeatAlreadyTakenException implements Exception {
  final List<String> conflictingSeats;

  const SeatAlreadyTakenException(this.conflictingSeats);

  @override
  String toString() {
    final joined = conflictingSeats.join(', ');
    return 'Seat(s) $joined are no longer available. Please choose different seat(s).';
  }
}

class BookingRepository {
  static const String bookingsCollection = 'bookings';

  final CloudinaryStorageService _storageService = CloudinaryStorageService();

  bool get _isFirestoreAvailable => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  fb_auth.User? get _currentUser =>
      _isFirestoreAvailable ? fb_auth.FirebaseAuth.instance.currentUser : null;

  // Local state cache for bookings (supports demo & offline mode)
  static final List<BookingModel> _localBookings = [];

  /// Clears in-memory booking cache when a user signs out so another user
  /// signing in never sees stale records.
  static void clearLocalCache() {
    _localBookings.clear();
  }

  Future<int> _nextBookingId() async {
    var maxId = 0;
    for (final b in _localBookings) {
      if (b.id > maxId) maxId = b.id;
    }

    if (_isFirestoreAvailable) {
      try {
        final snapshot = await _db.collection(bookingsCollection).get();
        for (final doc in snapshot.docs) {
          final raw = doc.data()['id'];
          final parsed = raw is int
              ? raw
              : (raw is num
                  ? raw.toInt()
                  : int.tryParse(raw?.toString() ?? doc.id) ?? 0);
          if (parsed > maxId) maxId = parsed;
        }
      } catch (e) {
        debugPrint('[BookingRepository] _nextBookingId warning: $e');
      }
    }

    return maxId > 0 ? maxId + 1 : DateTime.now().millisecondsSinceEpoch % 100000;
  }

  /// Pure validation helper used by both Firestore transaction locking and unit tests.
  /// Returns any seats in [requestedSeats] that are already booked or blocked.
  static List<String> findConflictingSeats({
    required List<String> requestedSeats,
    required Map<String, int> bookedSeats,
    required List<String> blockedSeats,
    int? ignoreBookingId,
  }) {
    final blockedSet = blockedSeats.toSet();
    final conflicts = <String>[];
    for (final seat in requestedSeats) {
      if (blockedSet.contains(seat)) {
        conflicts.add(seat);
        continue;
      }
      final existingBookingId = bookedSeats[seat];
      if (existingBookingId != null &&
          existingBookingId != 0 &&
          existingBookingId != ignoreBookingId) {
        conflicts.add(seat);
      }
    }
    return conflicts;
  }

  /// Persist a submitted booking to Cloud Firestore.
  ///
  /// When [booking.tripDateId] and [booking.selectedSeats] are present, runs an
  /// atomic Firestore transaction that verifies none of the seats were booked
  /// concurrently, locks them in `trip_dates/{tripDateId}.booked_seats`, and
  /// writes the booking document together.
  Future<BookingModel> createBooking(BookingModel booking) async {
    final nowString = DateTime.now().toString().substring(0, 19);
    final authUser = _currentUser;
    final newId = booking.id > 0 ? booking.id : await _nextBookingId();
    final created = booking.copyWith(
      id: newId,
      userId: (booking.userId != null && booking.userId!.isNotEmpty)
          ? booking.userId
          : authUser?.uid,
      bookingDate:
          booking.bookingDate.isNotEmpty ? booking.bookingDate : nowString,
    );

    if (_isFirestoreAvailable) {
      final bookingRef =
          _db.collection(bookingsCollection).doc(created.id.toString());
      final bookingPayload = {
        ...created.toJson(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (created.tripDateId != null && created.selectedSeats.isNotEmpty) {
        final tripDateRef = _db
            .collection(FirestoreCatalogService.tripDatesCollection)
            .doc(created.tripDateId.toString());

        await _db.runTransaction((tx) async {
          final tripSnap = await tx.get(tripDateRef);
          if (tripSnap.exists && tripSnap.data() != null) {
            final currentTrip =
                TripDateModel.fromJson(tripSnap.data()!, docId: tripSnap.id);
            final conflicts = findConflictingSeats(
              requestedSeats: created.selectedSeats,
              bookedSeats: currentTrip.bookedSeats,
              blockedSeats: currentTrip.blockedSeats,
              ignoreBookingId: created.id,
            );
            if (conflicts.isNotEmpty) {
              throw SeatAlreadyTakenException(conflicts);
            }

            final updatedBookedSeats = Map<String, int>.from(
              currentTrip.bookedSeats,
            );
            for (final seat in created.selectedSeats) {
              updatedBookedSeats[seat] = created.id;
            }
            tx.set(
              tripDateRef,
              {'booked_seats': updatedBookedSeats},
              SetOptions(merge: true),
            );
          }

          tx.set(bookingRef, bookingPayload, SetOptions(merge: true));
        });

        debugPrint(
          '[BookingRepository] Transactionally locked seats ${created.selectedSeats} on trip_date #${created.tripDateId} for booking #${created.id}',
        );
      } else {
        try {
          await bookingRef.set(bookingPayload, SetOptions(merge: true));
          debugPrint(
            '[BookingRepository] Saved booking #${created.id} to Cloud Firestore',
          );
        } catch (e) {
          debugPrint('[BookingRepository] createBooking Firestore error: $e');
        }
      }
    }

    _localBookings.removeWhere((b) => b.id == created.id);
    _localBookings.insert(0, created);
    return created;
  }

  /// Submit booking after customer reviews details, accepts terms, selects
  /// a payment method, and optionally attaches a payment transfer slip.
  ///
  /// Saved with `status: 0` (Pending Confirmation) so the agency admin can
  /// verify the payment slip and confirm the booking.
  Future<BookingModel> submitBookingWithPayment({
    required BookingModel booking,
    required String paymentMethod,
    required bool termsAccepted,
    Uint8List? paymentSlipBytes,
    String? paymentSlipFileName,
  }) async {
    // Pre-check Express seat availability BEFORE uploading payment slip to Cloudinary
    if (_isFirestoreAvailable &&
        booking.tripDateId != null &&
        booking.selectedSeats.isNotEmpty) {
      final tripSnap = await _db
          .collection(FirestoreCatalogService.tripDatesCollection)
          .doc(booking.tripDateId.toString())
          .get();
      if (tripSnap.exists && tripSnap.data() != null) {
        final currentTrip =
            TripDateModel.fromJson(tripSnap.data()!, docId: tripSnap.id);
        final conflicts = findConflictingSeats(
          requestedSeats: booking.selectedSeats,
          bookedSeats: currentTrip.bookedSeats,
          blockedSeats: currentTrip.blockedSeats,
        );
        if (conflicts.isNotEmpty) {
          throw SeatAlreadyTakenException(conflicts);
        }
      }
    }

    String? uploadedSlipUrl;
    final tempId = booking.id != 0
        ? booking.id
        : DateTime.now().millisecondsSinceEpoch % 100000;

    if (paymentSlipBytes != null &&
        paymentSlipBytes.isNotEmpty &&
        CloudinaryStorageService.isAvailable) {
      try {
        uploadedSlipUrl = await _storageService.uploadPaymentSlip(
          bytes: paymentSlipBytes,
          originalName: paymentSlipFileName ?? 'payment_slip.jpg',
          prefix: 'slip_$tempId',
        );
      } catch (e) {
        debugPrint(
          '[BookingRepository] Payment slip upload to Cloudinary failed: $e',
        );
        rethrow;
      }
    }

    final payload = booking.copyWith(
      bookingDate: booking.bookingDate.isNotEmpty
          ? booking.bookingDate
          : DateTime.now().toString().substring(0, 19),
      status: 0, // Pending Confirmation until admin verifies payment
      paymentMethod: paymentMethod,
      paymentSlipUrl: uploadedSlipUrl ?? booking.paymentSlipUrl,
      termsAccepted: termsAccepted,
    );

    return createBooking(payload);
  }

  /// Upload or replace a payment receipt slip for an existing booking.
  Future<String?> uploadPaymentSlip({
    required int bookingId,
    required Uint8List slipBytes,
    required String originalName,
    String? paymentMethod,
  }) async {
    if (!CloudinaryStorageService.isAvailable) return null;

    try {
      final url = await _storageService.uploadPaymentSlip(
        bytes: slipBytes,
        originalName: originalName,
        prefix: 'slip_$bookingId',
      );

      if (_isFirestoreAvailable) {
        final updateData = <String, dynamic>{
          'id': bookingId,
          'payment_slip_url': url,
          'updated_at': DateTime.now().toIso8601String(),
        };
        if (paymentMethod != null && paymentMethod.isNotEmpty) {
          updateData['payment_method'] = paymentMethod;
        }
        await _db
            .collection(bookingsCollection)
            .doc(bookingId.toString())
            .set(updateData, SetOptions(merge: true));
      }

      final idx = _localBookings.indexWhere((b) => b.id == bookingId);
      if (idx != -1) {
        _localBookings[idx] = _localBookings[idx].copyWith(
          paymentSlipUrl: url,
          paymentMethod: paymentMethod,
        );
      }

      return url;
    } catch (e) {
      debugPrint('[BookingRepository] uploadPaymentSlip error: $e');
      rethrow;
    }
  }

  /// Fetch bookings for the logged-in Firebase user from Cloud Firestore
  Future<List<BookingModel>> getMyBookings() async {
    if (_isFirestoreAvailable) {
      try {
        final snapshot = await _db.collection(bookingsCollection).get();
        final all = snapshot.docs
            .map((doc) => BookingModel.fromJson(doc.data(), docId: doc.id))
            .toList();

        final user = _currentUser;
        List<BookingModel> filtered;
        if (user != null) {
          final userEmail = user.email?.trim().toLowerCase() ?? '';
          filtered = all.where((b) {
            final matchesUid = b.userId != null && b.userId == user.uid;
            final matchesEmail = userEmail.isNotEmpty &&
                b.email.trim().toLowerCase() == userEmail;
            return matchesUid || matchesEmail;
          }).toList();
        } else {
          filtered = all;
        }

        filtered.sort((a, b) => b.id.compareTo(a.id));
        return filtered;
      } catch (e) {
        debugPrint('[BookingRepository] getMyBookings Firestore error: $e');
      }
    }

    return List.from(_localBookings);
  }

  /// Atomically updates or deletes a booking AND releases any Express Coach seats
  /// it held on `trip_dates/{tripDateId}`.
  Future<void> _updateOrDeleteBookingAndReleaseSeats({
    required int bookingId,
    Map<String, dynamic>? bookingUpdateData,
    bool deleteBooking = false,
    bool releaseSeats = false,
  }) async {
    final bookingRef =
        _db.collection(bookingsCollection).doc(bookingId.toString());

    await _db.runTransaction((tx) async {
      final bookingSnap = await tx.get(bookingRef);
      BookingModel? existing;
      if (bookingSnap.exists && bookingSnap.data() != null) {
        existing = BookingModel.fromJson(
          bookingSnap.data()!,
          docId: bookingSnap.id,
        );
      }

      if (releaseSeats &&
          existing != null &&
          existing.tripDateId != null &&
          existing.selectedSeats.isNotEmpty) {
        final tripDateRef = _db
            .collection(FirestoreCatalogService.tripDatesCollection)
            .doc(existing.tripDateId.toString());
        final tripSnap = await tx.get(tripDateRef);
        if (tripSnap.exists && tripSnap.data() != null) {
          final currentTrip =
              TripDateModel.fromJson(tripSnap.data()!, docId: tripSnap.id);
          final updatedSeats = Map<String, int>.from(currentTrip.bookedSeats);
          var removedAny = false;
          for (final seat in existing.selectedSeats) {
            if (updatedSeats[seat] == bookingId) {
              updatedSeats.remove(seat);
              removedAny = true;
            }
          }
          if (removedAny) {
            tx.update(tripDateRef, {'booked_seats': updatedSeats});
          }
        }
      }

      if (deleteBooking) {
        tx.delete(bookingRef);
      } else if (bookingUpdateData != null) {
        tx.set(bookingRef, bookingUpdateData, SetOptions(merge: true));
      }
    });
  }

  /// Cancel booking by Customer (Status = 2, CancelBy = 'u') and release seats.
  Future<bool> cancelBooking(int bookingId) async {
    var updatedRemote = false;

    if (_isFirestoreAvailable) {
      try {
        await _updateOrDeleteBookingAndReleaseSeats(
          bookingId: bookingId,
          releaseSeats: true,
          bookingUpdateData: {
            'id': bookingId,
            'status': 2,
            'cancel_by': 'u',
            'updated_at': DateTime.now().toIso8601String(),
          },
        );
        updatedRemote = true;
      } catch (e) {
        debugPrint('[BookingRepository] cancelBooking Firestore error: $e');
      }
    }

    final index = _localBookings.indexWhere((b) => b.id == bookingId);
    if (index != -1) {
      _localBookings[index] = _localBookings[index].copyWith(
        status: 2,
        cancelBy: 'u',
      );
      return true;
    }

    return updatedRemote;
  }

  /// Admin: Fetch all bookings across all users from Cloud Firestore
  Future<List<BookingModel>> getAllBookingsAdmin() async {
    if (_isFirestoreAvailable) {
      try {
        final snapshot = await _db.collection(bookingsCollection).get();
        final bookings = snapshot.docs
            .map((doc) => BookingModel.fromJson(doc.data(), docId: doc.id))
            .toList();
        bookings.sort((a, b) => b.id.compareTo(a.id));
        return bookings;
      } catch (e) {
        debugPrint(
          '[BookingRepository] getAllBookingsAdmin Firestore error: $e',
        );
      }
    }
    return List.from(_localBookings);
  }

  /// Admin: Update booking status (1 = Confirmed, 2 = Cancelled, 0 = Pending).
  /// When cancelling (`status == 2`), automatically releases any Express seats.
  Future<bool> updateBookingStatusAdmin(
    int bookingId,
    int status, {
    String cancelBy = 'a',
  }) async {
    var updatedRemote = false;

    // Confirming an advance booking means the deposit slip was verified.
    int? depositToRecord;

    if (_isFirestoreAvailable) {
      try {
        final updateData = <String, dynamic>{
          'id': bookingId,
          'status': status,
          'cancel_by': status == 2 ? cancelBy : null,
          'updated_at': DateTime.now().toIso8601String(),
        };

        if (status == 1) {
          final snap = await _db
              .collection(bookingsCollection)
              .doc(bookingId.toString())
              .get();
          if (snap.exists && snap.data() != null) {
            final existing = BookingModel.fromJson(snap.data()!, docId: snap.id);
            if (existing.isAdvance && existing.paidAmount < existing.advanceAmount) {
              depositToRecord = existing.advanceAmount;
              updateData['paid_amount'] = existing.advanceAmount;
            }
          }
        }

        await _updateOrDeleteBookingAndReleaseSeats(
          bookingId: bookingId,
          releaseSeats: status == 2,
          bookingUpdateData: updateData,
        );
        updatedRemote = true;
      } catch (e) {
        debugPrint(
          '[BookingRepository] updateBookingStatusAdmin Firestore error: $e',
        );
      }
    }

    final index = _localBookings.indexWhere((b) => b.id == bookingId);
    if (index != -1) {
      final local = _localBookings[index];
      final record = status == 1 &&
          local.isAdvance &&
          local.paidAmount < local.advanceAmount;
      _localBookings[index] = local.copyWith(
        status: status,
        cancelBy: status == 2 ? cancelBy : null,
        clearCancelBy: status != 2,
        paidAmount: record ? (depositToRecord ?? local.advanceAmount) : null,
      );
      return true;
    }

    return updatedRemote;
  }

  /// Admin: mark the remaining balance of an advance booking as fully paid.
  Future<bool> markBalancePaidAdmin(BookingModel booking) async {
    var updatedRemote = false;

    if (_isFirestoreAvailable) {
      try {
        await _db.collection(bookingsCollection).doc(booking.id.toString()).set(
          {
            'id': booking.id,
            'paid_amount': booking.totalPrice,
            'updated_at': DateTime.now().toIso8601String(),
          },
          SetOptions(merge: true),
        );
        updatedRemote = true;
      } catch (e) {
        debugPrint('[BookingRepository] markBalancePaidAdmin error: $e');
      }
    }

    final index = _localBookings.indexWhere((b) => b.id == booking.id);
    if (index != -1) {
      _localBookings[index] =
          _localBookings[index].copyWith(paidAmount: booking.totalPrice);
      return true;
    }

    return updatedRemote;
  }

  /// Customer: upload the payment slip for the remaining balance.
  Future<String?> uploadBalanceSlip({
    required int bookingId,
    required Uint8List slipBytes,
    required String originalName,
  }) async {
    if (!CloudinaryStorageService.isAvailable) return null;

    try {
      final url = await _storageService.uploadPaymentSlip(
        bytes: slipBytes,
        originalName: originalName,
        prefix: 'balance_$bookingId',
      );

      if (_isFirestoreAvailable) {
        await _db.collection(bookingsCollection).doc(bookingId.toString()).set(
          {
            'id': bookingId,
            'balance_slip_url': url,
            'updated_at': DateTime.now().toIso8601String(),
          },
          SetOptions(merge: true),
        );
      }

      final idx = _localBookings.indexWhere((b) => b.id == bookingId);
      if (idx != -1) {
        _localBookings[idx] = _localBookings[idx].copyWith(balanceSlipUrl: url);
      }

      return url;
    } catch (e) {
      debugPrint('[BookingRepository] uploadBalanceSlip error: $e');
      rethrow;
    }
  }

  /// Admin: Delete a booking record from Cloud Firestore and release its seats.
  Future<bool> deleteBookingAdmin(int bookingId) async {
    if (_isFirestoreAvailable) {
      try {
        await _updateOrDeleteBookingAndReleaseSeats(
          bookingId: bookingId,
          deleteBooking: true,
          releaseSeats: true,
        );
      } catch (e) {
        debugPrint('[BookingRepository] deleteBookingAdmin Firestore error: $e');
      }
    }

    _localBookings.removeWhere((b) => b.id == bookingId);
    return true;
  }
}
