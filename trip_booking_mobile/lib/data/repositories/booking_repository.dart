import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/booking_model.dart';
import '../services/firebase_storage_service.dart';

class BookingRepository {
  static const String bookingsCollection = 'bookings';

  final FirebaseStorageService _storageService = FirebaseStorageService();

  bool get _isFirestoreAvailable => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  fb_auth.User? get _currentUser =>
      _isFirestoreAvailable ? fb_auth.FirebaseAuth.instance.currentUser : null;

  // Local state cache for bookings (supports demo & offline mode)
  static final List<BookingModel> _localBookings = [
    BookingModel(
      id: 41,
      name: 'Demo Traveler',
      email: 'traveler@example.com',
      phone: '09123456789',
      packageId: 14,
      packageName: 'Bagan & Mount Popa Explorer',
      price: 300000,
      quantity: 2,
      carPrice: 600000,
      totalPrice: 1200000,
      departureDate: '2024-11-20',
      arrivalDate: '2024-11-23',
      bookingDate: '2024-10-10 14:15:00',
      status: 1, // Confirmed
    ),
  ];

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

  /// Create a new booking in Cloud Firestore (Only confirmed bookings with status == 1 are persisted)
  Future<BookingModel> createBooking(BookingModel booking) async {
    final nowString = DateTime.now().toString().substring(0, 19);

    // If the booking is not confirmed, DO NOT store to the database!
    if (booking.status != 1) {
      debugPrint(
        '[BookingRepository] Booking is not confirmed (status: ${booking.status}). Skipping DB insertion.',
      );
      final draftId = booking.id != 0
          ? booking.id
          : DateTime.now().millisecondsSinceEpoch % 100000;
      return booking.copyWith(
        id: draftId,
        bookingDate:
            booking.bookingDate.isNotEmpty ? booking.bookingDate : nowString,
      );
    }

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
      try {
        await _db
            .collection(bookingsCollection)
            .doc(created.id.toString())
            .set(
              {
                ...created.toJson(),
                'updated_at': DateTime.now().toIso8601String(),
              },
              SetOptions(merge: true),
            );
        debugPrint(
          '[BookingRepository] Saved booking #${created.id} to Cloud Firestore',
        );
      } catch (e) {
        debugPrint('[BookingRepository] createBooking Firestore error: $e');
      }
    }

    _localBookings.removeWhere((b) => b.id == created.id);
    _localBookings.insert(0, created);
    return created;
  }

  /// Confirm booking and upload signature: creates or finalizes the booking with status: 1 (Confirmed)
  Future<BookingModel> confirmBookingWithSignature({
    required BookingModel booking,
    required Uint8List signatureBytes,
  }) async {
    String? signatureUrl;
    final tempId = booking.id != 0
        ? booking.id
        : DateTime.now().millisecondsSinceEpoch % 100000;
    final fileName =
        'sign_${tempId}_${DateTime.now().millisecondsSinceEpoch}.png';

    if (FirebaseStorageService.isAvailable) {
      try {
        // Upload binary signature PNG to Firebase Storage folder 'signatures'
        signatureUrl = await _storageService.uploadSignature(
          bytes: signatureBytes,
          fileName: fileName,
        );
      } catch (e) {
        debugPrint(
          '[BookingRepository] Signature upload to Firebase Storage failed: $e',
        );
      }
    }

    // If booking was not yet created in DB (id == 0), create it now with status: 1 (CONFIRMED)
    if (booking.id == 0) {
      final confirmedPayload = booking.copyWith(
        id: 0,
        bookingDate: DateTime.now().toString().substring(0, 19),
        status: 1, // CONFIRMED upon clicking 'Confirm & Generate Voucher'
        signatureUrl: signatureUrl,
      );

      return createBooking(confirmedPayload);
    }

    // If booking already exists, mark confirmed (status = 1) and attach signature
    final confirmed = booking.copyWith(
      status: 1,
      signatureUrl: signatureUrl ?? booking.signatureUrl,
    );

    if (_isFirestoreAvailable) {
      try {
        final updateData = <String, dynamic>{
          ...confirmed.toJson(),
          'status': 1,
          'updated_at': DateTime.now().toIso8601String(),
        };
        if (signatureUrl != null) {
          updateData['signature_url'] = signatureUrl;
        }
        await _db
            .collection(bookingsCollection)
            .doc(booking.id.toString())
            .set(updateData, SetOptions(merge: true));
      } catch (e) {
        debugPrint(
          '[BookingRepository] confirmBookingWithSignature Firestore error: $e',
        );
      }
    }

    final idx = _localBookings.indexWhere((b) => b.id == booking.id);
    if (idx != -1) {
      _localBookings[idx] = confirmed;
    } else {
      _localBookings.insert(0, confirmed);
    }

    return confirmed;
  }

  /// Upload customer signature to Firebase Storage and update Firestore booking
  Future<String?> uploadSignature(int bookingId, Uint8List signatureBytes) async {
    final fileName =
        'sign_${bookingId}_${DateTime.now().millisecondsSinceEpoch}.png';

    if (FirebaseStorageService.isAvailable) {
      try {
        final url = await _storageService.uploadSignature(
          bytes: signatureBytes,
          fileName: fileName,
        );

        if (_isFirestoreAvailable) {
          await _db
              .collection(bookingsCollection)
              .doc(bookingId.toString())
              .set(
                {
                  'id': bookingId,
                  'signature_url': url,
                  'updated_at': DateTime.now().toIso8601String(),
                },
                SetOptions(merge: true),
              );
        }

        return url;
      } catch (e) {
        debugPrint('[BookingRepository] uploadSignature error: $e');
      }
    }

    return null;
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

  /// Cancel booking by Customer (Status = 2, CancelBy = 'u')
  Future<bool> cancelBooking(int bookingId) async {
    var updatedRemote = false;

    if (_isFirestoreAvailable) {
      try {
        await _db.collection(bookingsCollection).doc(bookingId.toString()).set(
          {
            'id': bookingId,
            'status': 2,
            'cancel_by': 'u',
            'updated_at': DateTime.now().toIso8601String(),
          },
          SetOptions(merge: true),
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

  /// Admin: Update booking status (1 = Confirmed, 2 = Cancelled, 0 = Pending)
  Future<bool> updateBookingStatusAdmin(
    int bookingId,
    int status, {
    String cancelBy = 'a',
  }) async {
    var updatedRemote = false;

    if (_isFirestoreAvailable) {
      try {
        await _db.collection(bookingsCollection).doc(bookingId.toString()).set(
          {
            'id': bookingId,
            'status': status,
            'cancel_by': status == 2 ? cancelBy : null,
            'updated_at': DateTime.now().toIso8601String(),
          },
          SetOptions(merge: true),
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
      _localBookings[index] = _localBookings[index].copyWith(
        status: status,
        cancelBy: status == 2 ? cancelBy : null,
        clearCancelBy: status != 2,
      );
      return true;
    }

    return updatedRemote;
  }

  /// Admin: Delete a booking record from Cloud Firestore
  Future<bool> deleteBookingAdmin(int bookingId) async {
    if (_isFirestoreAvailable) {
      try {
        await _db
            .collection(bookingsCollection)
            .doc(bookingId.toString())
            .delete();
      } catch (e) {
        debugPrint('[BookingRepository] deleteBookingAdmin Firestore error: $e');
      }
    }

    _localBookings.removeWhere((b) => b.id == bookingId);
    return true;
  }
}
