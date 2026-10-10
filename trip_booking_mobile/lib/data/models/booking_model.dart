import 'package:flutter/material.dart';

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
  final String? signatureUrl;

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
    this.signatureUrl,
  });

  bool get isPending => status == 0;
  bool get isConfirmed => status == 1;
  bool get isCancelled => status == 2;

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

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as int,
      userId: json['user_id'] as String?,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      packageId: json['package_id'] as int? ?? 0,
      packageName: json['package_name'] as String? ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      carPrice: (json['car_price'] as num?)?.toInt() ?? 0,
      totalPrice: (json['total_price'] as num?)?.toInt() ?? 0,
      departureDate: json['departure_date'] as String? ?? '',
      arrivalDate: json['arrival_date'] as String? ?? '',
      bookingDate: json['booking_date'] as String? ?? '',
      message: json['message'] as String?,
      status: (json['status'] as num?)?.toInt() ?? 0,
      cancelBy: json['cancel_by'] as String?,
      signatureUrl: json['signature_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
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
      'message': message,
      'status': status,
      'signature_url': signatureUrl,
    };
  }
}
