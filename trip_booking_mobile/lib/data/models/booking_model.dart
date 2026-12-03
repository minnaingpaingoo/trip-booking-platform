import 'package:flutter/material.dart';
import '../services/cloudinary_storage_service.dart';

class BookingModel {
  final int id;
  final String? userId;
  final String name;
  final String email;
  final String phone;
  final int packageId;
  final String packageName;
  final int price;
  final int quantity;
  final int carPrice;
  final int totalPrice;
  final String departureDate;
  final String arrivalDate;
  final String bookingDate;
  final String? message;
  final int status; // 0: Pending, 1: Confirmed, 2: Cancelled
  final String? cancelBy;
  final String? paymentMethod;
  final String? paymentSlipUrl;
  final bool termsAccepted;

  // Vehicle & Express Seat Selection fields
  final int? vehicleId;
  final String? vehicleName;
  final int? tripDateId;
  final List<String> selectedSeats;

  // Hotel Selection fields (Standard = 0 MMK, Upgrade = per-person surcharge)
  final int? hotelId;
  final String? hotelName;
  final String? hotelRoomType;
  final int hotelExtraPricePerPerson;
  final int hotelPrice;

  // Advance payment (deposit) fields
  /// 'full' (default) or 'advance'.
  final String paymentType;

  /// Deposit amount the customer must pay up-front (advance bookings only).
  final int advanceAmount;

  /// Amount verified/received by the admin so far (advance bookings only).
  final int paidAmount;

  /// yyyy-MM-dd date by which the remaining balance must be paid.
  final String? balanceDueDate;

  /// Payment slip uploaded by the customer for the remaining balance.
  final String? balanceSlipUrl;

  BookingModel({
    required this.id,
    this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.packageId,
    required this.packageName,
    required this.price,
    required this.quantity,
    this.carPrice = 0,
    required this.totalPrice,
    required this.departureDate,
    required this.arrivalDate,
    required this.bookingDate,
    this.message,
    this.status = 0,
    this.cancelBy,
    this.paymentMethod,
    this.paymentSlipUrl,
    this.termsAccepted = false,
    this.vehicleId,
    this.vehicleName,
    this.tripDateId,
    this.selectedSeats = const [],
    this.hotelId,
    this.hotelName,
    this.hotelRoomType,
    this.hotelExtraPricePerPerson = 0,
    this.hotelPrice = 0,
    this.paymentType = 'full',
    this.advanceAmount = 0,
    this.paidAmount = 0,
    this.balanceDueDate,
    this.balanceSlipUrl,
  });

  bool get isPending => status == 0;
  bool get isConfirmed => status == 1;
  bool get isCancelled => status == 2;

  bool get hasSelectedSeats => selectedSeats.isNotEmpty;
  String get formattedSeats => selectedSeats.join(', ');
  bool get hasHotel => hotelName != null && hotelName!.trim().isNotEmpty;
  bool get hasVehicle => vehicleName != null && vehicleName!.trim().isNotEmpty;

  String? get resolvedPaymentSlipUrl => CloudinaryStorageService.resolveImageUrl(
        paymentSlipUrl,
        folder: CloudinaryStorageService.paymentSlipsFolder,
      );

  bool get hasPaymentSlip =>
      resolvedPaymentSlipUrl != null && resolvedPaymentSlipUrl!.isNotEmpty;

  // ---------------------------------------------------------------------
  // Advance payment helpers
  // ---------------------------------------------------------------------
  bool get isAdvance => paymentType == 'advance' && advanceAmount > 0;

  /// Amount the customer needs to transfer when submitting the booking.
  int get amountDueNow => isAdvance ? advanceAmount : totalPrice;

  /// Balance remaining after the deposit is paid.
  int get balanceAfterDeposit =>
      isAdvance ? (totalPrice - advanceAmount).clamp(0, totalPrice) : 0;

  /// Amount still unpaid based on what the admin has verified.
  int get remainingBalance =>
      isAdvance ? (totalPrice - paidAmount).clamp(0, totalPrice) : 0;

  bool get isDepositPaid => isAdvance && paidAmount >= advanceAmount;

  bool get isFullyPaid => !isAdvance || paidAmount >= totalPrice;

  bool get hasBalanceSlip =>
      balanceSlipUrl != null && balanceSlipUrl!.trim().isNotEmpty;

  String? get resolvedBalanceSlipUrl => CloudinaryStorageService.resolveImageUrl(
        balanceSlipUrl,
        folder: CloudinaryStorageService.paymentSlipsFolder,
      );

  DateTime? get balanceDueDateTime =>
      balanceDueDate == null ? null : DateTime.tryParse(balanceDueDate!);

  /// True when a confirmed advance booking still has an unpaid balance
  /// and the due date has passed.
  bool get isBalanceOverdue {
    if (!isAdvance || !isConfirmed || isFullyPaid) return false;
    final due = balanceDueDateTime;
    if (due == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return due.isBefore(today);
  }

  /// Short payment status label (null for normal full-payment bookings).
  String? get paymentStatusText {
    if (!isAdvance) return null;
    if (isCancelled) return 'Advance Booking';
    if (isFullyPaid) return 'Fully Paid';
    if (isDepositPaid) return isBalanceOverdue ? 'Balance Overdue' : 'Deposit Paid';
    return 'Deposit Pending';
  }

  String get statusText {
    if (status == 0) return 'Pending Confirmation';
    if (status == 1) return 'Confirmed';
    if (status == 2) {
      if (cancelBy == 'u') return 'Cancelled by You';
      return 'Cancelled by Agency';
    }
    return 'Unknown';
  }

  /// Status label for the admin panel (cancellations are described from the admin's point of view).
  String get adminStatusText {
    if (status == 2) {
      return cancelBy == 'u' ? 'Cancelled by Customer' : 'Cancelled by Agency';
    }
    return statusText;
  }

  Color get statusColor {
    if (status == 0) return const Color(0xFFF77F00); // Amber Orange
    if (status == 1) return const Color(0xFF06D6A0); // Emerald Green
    if (status == 2) return const Color(0xFFE63946); // Crimson Red
    return Colors.grey;
  }

  BookingModel copyWith({
    int? id,
    String? userId,
    String? name,
    String? email,
    String? phone,
    int? packageId,
    String? packageName,
    int? price,
    int? quantity,
    int? carPrice,
    int? totalPrice,
    String? departureDate,
    String? arrivalDate,
    String? bookingDate,
    String? message,
    int? status,
    String? cancelBy,
    bool clearCancelBy = false,
    String? paymentMethod,
    String? paymentSlipUrl,
    bool? termsAccepted,
    int? vehicleId,
    String? vehicleName,
    int? tripDateId,
    List<String>? selectedSeats,
    int? hotelId,
    String? hotelName,
    String? hotelRoomType,
    int? hotelExtraPricePerPerson,
    int? hotelPrice,
    String? paymentType,
    int? advanceAmount,
    int? paidAmount,
    String? balanceDueDate,
    String? balanceSlipUrl,
  }) {
    return BookingModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      packageId: packageId ?? this.packageId,
      packageName: packageName ?? this.packageName,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      carPrice: carPrice ?? this.carPrice,
      totalPrice: totalPrice ?? this.totalPrice,
      departureDate: departureDate ?? this.departureDate,
      arrivalDate: arrivalDate ?? this.arrivalDate,
      bookingDate: bookingDate ?? this.bookingDate,
      message: message ?? this.message,
      status: status ?? this.status,
      cancelBy: clearCancelBy ? null : (cancelBy ?? this.cancelBy),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentSlipUrl: paymentSlipUrl ?? this.paymentSlipUrl,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleName: vehicleName ?? this.vehicleName,
      tripDateId: tripDateId ?? this.tripDateId,
      selectedSeats: selectedSeats ?? this.selectedSeats,
      hotelId: hotelId ?? this.hotelId,
      hotelName: hotelName ?? this.hotelName,
      hotelRoomType: hotelRoomType ?? this.hotelRoomType,
      hotelExtraPricePerPerson:
          hotelExtraPricePerPerson ?? this.hotelExtraPricePerPerson,
      hotelPrice: hotelPrice ?? this.hotelPrice,
      paymentType: paymentType ?? this.paymentType,
      advanceAmount: advanceAmount ?? this.advanceAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      balanceDueDate: balanceDueDate ?? this.balanceDueDate,
      balanceSlipUrl: balanceSlipUrl ?? this.balanceSlipUrl,
    );
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    final parsed = _parseInt(value, fallback: -1);
    return parsed > 0 ? parsed : null;
  }

  static bool _parseBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1' || normalized == 'yes') {
        return true;
      }
      if (normalized == 'false' || normalized == '0' || normalized == 'no') {
        return false;
      }
    }
    return fallback;
  }

  static String? _parseNullableString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is List) {
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory BookingModel.fromJson(Map<String, dynamic> json, {String? docId}) {
    final parsedId = _parseInt(
      json['id'] ?? docId,
      fallback: docId != null ? docId.hashCode.abs() : 0,
    );

    return BookingModel(
      id: parsedId,
      userId: _parseNullableString(json['user_id'] ?? json['userId']),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      packageId: _parseInt(json['package_id'] ?? json['packageId']),
      packageName:
          (json['package_name'] ?? json['packageName'] ?? '').toString(),
      price: _parseInt(json['price']),
      quantity: _parseInt(json['quantity'], fallback: 1),
      carPrice: _parseInt(json['car_price'] ?? json['carPrice']),
      totalPrice: _parseInt(json['total_price'] ?? json['totalPrice']),
      departureDate:
          (json['departure_date'] ?? json['departureDate'] ?? '').toString(),
      arrivalDate:
          (json['arrival_date'] ?? json['arrivalDate'] ?? '').toString(),
      bookingDate: (json['booking_date'] ??
              json['bookingDate'] ??
              json['created_at'] ??
              '')
          .toString(),
      message: _parseNullableString(json['message']),
      status: _parseInt(json['status']),
      cancelBy: _parseNullableString(json['cancel_by'] ?? json['cancelBy']),
      paymentMethod:
          _parseNullableString(json['payment_method'] ?? json['paymentMethod']),
      paymentSlipUrl: _parseNullableString(
        json['payment_slip_url'] ?? json['paymentSlipUrl'],
      ),
      termsAccepted: _parseBool(
        json['terms_accepted'] ?? json['termsAccepted'],
        fallback: false,
      ),
      vehicleId: _parseNullableInt(json['vehicle_id'] ?? json['vehicleId']),
      vehicleName:
          _parseNullableString(json['vehicle_name'] ?? json['vehicleName']),
      tripDateId: _parseNullableInt(json['trip_date_id'] ?? json['tripDateId']),
      selectedSeats:
          _parseStringList(json['selected_seats'] ?? json['selectedSeats']),
      hotelId: _parseNullableInt(json['hotel_id'] ?? json['hotelId']),
      hotelName: _parseNullableString(json['hotel_name'] ?? json['hotelName']),
      hotelRoomType: _parseNullableString(
        json['hotel_room_type'] ?? json['hotelRoomType'],
      ),
      hotelExtraPricePerPerson: _parseInt(
        json['hotel_extra_price_per_person'] ??
            json['hotelExtraPricePerPerson'],
      ),
      hotelPrice: _parseInt(json['hotel_price'] ?? json['hotelPrice']),
      paymentType:
          _parseNullableString(json['payment_type'] ?? json['paymentType']) ??
              'full',
      advanceAmount:
          _parseInt(json['advance_amount'] ?? json['advanceAmount']),
      paidAmount: _parseInt(json['paid_amount'] ?? json['paidAmount']),
      balanceDueDate: _parseNullableString(
        json['balance_due_date'] ?? json['balanceDueDate'],
      ),
      balanceSlipUrl: _parseNullableString(
        json['balance_slip_url'] ?? json['balanceSlipUrl'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'email': email,
      'phone': phone,
      'package_id': packageId,
      'package_name': packageName,
      'price': price,
      'quantity': quantity,
      'car_price': carPrice,
      'total_price': totalPrice,
      'departure_date': departureDate,
      'arrival_date': arrivalDate,
      'booking_date': bookingDate,
      'message': message,
      'status': status,
      'cancel_by': cancelBy,
      'payment_method': paymentMethod,
      'payment_slip_url': paymentSlipUrl,
      'terms_accepted': termsAccepted,
      'vehicle_id': vehicleId,
      'vehicle_name': vehicleName,
      'trip_date_id': tripDateId,
      'selected_seats': selectedSeats,
      'hotel_id': hotelId,
      'hotel_name': hotelName,
      'hotel_room_type': hotelRoomType,
      'hotel_extra_price_per_person': hotelExtraPricePerPerson,
      'hotel_price': hotelPrice,
      'payment_type': paymentType,
      'advance_amount': advanceAmount,
      'paid_amount': paidAmount,
      'balance_due_date': balanceDueDate,
      'balance_slip_url': balanceSlipUrl,
    };
  }
}
