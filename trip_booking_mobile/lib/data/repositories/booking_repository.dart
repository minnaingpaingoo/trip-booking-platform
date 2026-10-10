import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../models/booking_model.dart';

class BookingRepository {
  SupabaseClient? get _client {
    if (!SupabaseConfig.isConfigured) return null;
    return Supabase.instance.client;
  }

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
      status: 0, // Pending
    ),
  ];

  /// Create a new booking
  Future<BookingModel> createBooking(BookingModel booking) async {
    if (_client != null) {
      try {
        final user = _client!.auth.currentUser;
        final payload = booking.toJson();
        if (user != null) payload['user_id'] = user.id;

        final result = await _client!
            .from('bookings')
            .insert(payload)
            .select()
            .single();

        final created = BookingModel.fromJson(result);
        _localBookings.insert(0, created);
        return created;
      } catch (e) {
        // Fallback to local
      }
    }

    final newId = DateTime.now().millisecondsSinceEpoch % 100000;
    final created = BookingModel(
      id: newId,
      name: booking.name,
      email: booking.email,
      phone: booking.phone,
      packageId: booking.packageId,
      packageName: booking.packageName,
      price: booking.price,
      quantity: booking.quantity,
      carPrice: booking.carPrice,
      totalPrice: booking.totalPrice,
      departureDate: booking.departureDate,
      arrivalDate: booking.arrivalDate,
      bookingDate: DateTime.now().toString().substring(0, 19),
      message: booking.message,
      status: 0,
    );

    _localBookings.insert(0, created);
    return created;
  }

  /// Upload customer signature to Supabase Storage
  Future<String?> uploadSignature(int bookingId, Uint8List signatureBytes) async {
    final fileName = 'sign_${bookingId}_${DateTime.now().millisecondsSinceEpoch}.png';

    if (_client != null) {
      try {
        // 1. Upload to Supabase Storage
        await _client!.storage
            .from('signatures')
            .uploadBinary(fileName, signatureBytes);

        // 2. Retrieve public URL
        final url = _client!.storage.from('signatures').getPublicUrl(fileName);

        // 3. Update booking record
        await _client!
            .from('bookings')
            .update({'signature_url': url})
            .eq('id', bookingId);

        return url;
      } catch (e) {
        // Handle error or fallback
      }
    }

    return null;
  }

  /// Fetch bookings for the logged-in user
  Future<List<BookingModel>> getMyBookings() async {
    if (_client != null) {
      try {
        final user = _client!.auth.currentUser;
        var query = _client!.from('bookings').select();
        if (user != null) {
          query = query.eq('user_id', user.id);
        }
        final data = await query.order('id', ascending: false);
        return (data as List).map((e) => BookingModel.fromJson(e)).toList();
      } catch (e) {
        // Fallback
      }
    }

    return List.from(_localBookings);
  }

  /// Cancel booking by Customer (Status = 2, CancelBy = 'u')
  Future<bool> cancelBooking(int bookingId) async {
    if (_client != null) {
      try {
        await _client!.from('bookings').update({
          'status': 2,
          'cancel_by': 'u',
        }).eq('id', bookingId);
      } catch (e) {
        // Fallback
      }
    }

    final index = _localBookings.indexWhere((b) => b.id == bookingId);
    if (index != -1) {
      final old = _localBookings[index];
      _localBookings[index] = BookingModel(
        id: old.id,
        userId: old.userId,
        name: old.name,
        email: old.email,
        phone: old.phone,
        packageId: old.packageId,
        packageName: old.packageName,
        price: old.price,
        quantity: old.quantity,
        carPrice: old.carPrice,
        totalPrice: old.totalPrice,
        departureDate: old.departureDate,
        arrivalDate: old.arrivalDate,
        bookingDate: old.bookingDate,
        message: old.message,
        status: 2,
        cancelBy: 'u',
      );
      return true;
    }
    return false;
  }

  /// Admin: Fetch all bookings across all users
  Future<List<BookingModel>> getAllBookingsAdmin() async {
    if (_client != null) {
      try {
        final data = await _client!
            .from('bookings')
            .select()
            .order('id', ascending: false);
        return (data as List).map((e) => BookingModel.fromJson(e)).toList();
      } catch (e) {
        // Fallback to local
      }
    }
    return List.from(_localBookings);
  }

  /// Admin: Update booking status (1 = Confirmed, 2 = Cancelled, 0 = Pending)
  Future<bool> updateBookingStatusAdmin(int bookingId, int status, {String cancelBy = 'a'}) async {
    if (_client != null) {
      try {
        await _client!.from('bookings').update({
          'status': status,
          'cancel_by': status == 2 ? cancelBy : null,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', bookingId);
      } catch (e) {
        // Fallback
      }
    }

    final index = _localBookings.indexWhere((b) => b.id == bookingId);
    if (index != -1) {
      final old = _localBookings[index];
      _localBookings[index] = BookingModel(
        id: old.id,
        userId: old.userId,
        name: old.name,
        email: old.email,
        phone: old.phone,
        packageId: old.packageId,
        packageName: old.packageName,
        price: old.price,
        quantity: old.quantity,
        carPrice: old.carPrice,
        totalPrice: old.totalPrice,
        departureDate: old.departureDate,
        arrivalDate: old.arrivalDate,
        bookingDate: old.bookingDate,
        message: old.message,
        signatureUrl: old.signatureUrl,
        status: status,
        cancelBy: status == 2 ? cancelBy : null,
      );
      return true;
    }
    return false;
  }

  /// Admin: Delete a booking record
  Future<bool> deleteBookingAdmin(int bookingId) async {
    if (_client != null) {
      try {
        await _client!.from('bookings').delete().eq('id', bookingId);
      } catch (e) {
        // Fallback
      }
    }

    _localBookings.removeWhere((b) => b.id == bookingId);
    return true;
  }
}
