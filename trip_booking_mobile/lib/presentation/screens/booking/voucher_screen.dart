import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../data/models/booking_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

class VoucherScreen extends StatelessWidget {
  final BookingModel booking;

  const VoucherScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Voucher'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                // Success Banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade200),
                  ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF06D6A0), size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Booking Submitted Successfully!\nPlease complete payment to confirm your seat.',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF026C51)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Voucher Document Card
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Agency Header
                    Text(
                      'TRIP BOOKING PLATFORM',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Malar Myaing 8th Street, Ward 14, Hlaing Township, Yangon',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      'Phone: (+95) 9-1234-5678 | Email: contact@tripbookingplatform.com',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                    const Divider(height: 28),

                    // Voucher Number & Date
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Booking ID: #BK${booking.id}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Text(
                          Formatters.formatDateString(booking.departureDate),
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Booking Breakdown Table
                    _buildRow('Tourist Name', booking.name),
                    _buildRow('Phone', booking.phone),
                    _buildRow('Email', booking.email),
                    _buildRow('Tour Package', booking.packageName),
                    _buildRow('Departure Date', Formatters.formatDateString(booking.departureDate)),
                    _buildRow('Return Date', Formatters.formatDateString(booking.arrivalDate)),
                    _buildRow('Tourists', '${booking.quantity} Person(s)'),
                    _buildRow('Package Price', Formatters.formatCurrency(booking.price)),
                    if (booking.carPrice > 0)
                      _buildRow('Vehicle Price', Formatters.formatCurrency(booking.carPrice)),
                    const Divider(height: 20),
                    _buildRow('Total Amount', Formatters.formatCurrency(booking.totalPrice), isTotal: true),

                    const Divider(height: 28),

                    // Payment QR Code & Instructions
                    const Text(
                      'Scan KBZ Pay to Transfer',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    QrImageView(
                      data: 'kbzpay://pay?amount=${booking.totalPrice}&orderId=${booking.id}',
                      version: QrVersions.auto,
                      size: 160.0,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Other Payment Accounts:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          const SizedBox(height: 4),
                          const Text('• Wave Pay: 09790663667 (U Naing Paing Oo)', style: TextStyle(fontSize: 12)),
                          const Text('• KBZ Mobile Banking: 07330107300878201', style: TextStyle(fontSize: 12)),
                          const SizedBox(height: 6),
                          Text(
                            'After payment, please send screenshot via Viber to 09790663667 for instant confirmation.',
                            style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade800),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    Text(
                      '*Please complete payment within 2 hours of booking.',
                      style: TextStyle(color: Colors.red.shade700, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Return Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                icon: const Icon(Icons.home),
                label: const Text('Back to Home'),
              ),
            ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: isTotal ? AppTheme.textPrimary : Colors.grey.shade700, fontSize: isTotal ? 15 : 13)),
          const SizedBox(width: 8),
          Flexible(
            child: isTotal
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        color: AppTheme.primary,
                      ),
                    ),
                  )
                : Text(
                    value,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: AppTheme.textPrimary,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
