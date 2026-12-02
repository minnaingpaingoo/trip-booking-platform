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
  });

  bool get isPending => status == 0;
  bool get isConfirmed => status == 1;
  bool get isCancelled => status == 2;

  String? get resolvedPaymentSlipUrl => CloudinaryStorageService.resolveImageUrl(
        paymentSlipUrl,
        folder: CloudinaryStorageService.paymentSlipsFolder,
      );

  bool get hasPaymentSlip =>
      resolvedPaymentSlipUrl != null && resolvedPaymentSlipUrl!.isNotEmpty;

  String get statusText {
    if (status == 0) return 'Pending Confirmation';
    if (status == 1) return 'Confirmed';
    if (status == 2) {
      if (cancelBy == 'u') return 'Cancelled by You';
      return 'Cancelled by Agency';
    }
    return 'Unknown';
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
    );
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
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
      packageName: (json['package_name'] ?? json['packageName'] ?? '').toString(),
      price: _parseInt(json['price']),
      quantity: _parseInt(json['quantity'], fallback: 1),
      carPrice: _parseInt(json['car_price'] ?? json['carPrice']),
      totalPrice: _parseInt(json['total_price'] ?? json['totalPrice']),
      departureDate:
          (json['departure_date'] ?? json['departureDate'] ?? '').toString(),
      arrivalDate:
          (json['arrival_date'] ?? json['arrivalDate'] ?? '').toString(),
      bookingDate:
          (json['booking_date'] ?? json['bookingDate'] ?? json['created_at'] ?? '')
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
    };
  }
}
