import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking_model.dart';
import '../../../state/providers.dart';

class VoucherScreen extends ConsumerStatefulWidget {
  final BookingModel booking;
  final bool isAdminView;

  const VoucherScreen({
    super.key,
    required this.booking,
    this.isAdminView = false,
  });

  @override
  ConsumerState<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends ConsumerState<VoucherScreen> {
  final ImagePicker _picker = ImagePicker();
  late BookingModel _booking;
  bool _isUploadingSlip = false;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  Future<void> _uploadSlipLater() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;

      setState(() => _isUploadingSlip = true);
      final bytes = await file.readAsBytes();
      final url = await ref.read(bookingRepositoryProvider).uploadPaymentSlip(
            bookingId: _booking.id,
            slipBytes: bytes,
            originalName: file.name,
            paymentMethod: _booking.paymentMethod == 'Pay Later'
                ? 'KBZPay / Transfer'
                : _booking.paymentMethod,
          );

      if (url != null && mounted) {
        setState(() {
          _booking = _booking.copyWith(
            paymentSlipUrl: url,
            paymentMethod: _booking.paymentMethod == 'Pay Later'
                ? 'KBZPay / Transfer'
                : _booking.paymentMethod,
          );
        });
        ref.read(myBookingsProvider.notifier).loadBookings();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment slip uploaded! Admin will verify shortly.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload payment slip: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingSlip = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Voucher'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                // Customer Status Banner (omitted in Admin Panel voucher view)
                if (!widget.isAdminView) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: booking.isConfirmed
                          ? Colors.green.shade50
                          : (booking.isCancelled
                              ? Colors.red.shade50
                              : Colors.amber.shade50),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: booking.isConfirmed
                            ? Colors.green.shade200
                            : (booking.isCancelled
                                ? Colors.red.shade200
                                : Colors.amber.shade200),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          booking.isConfirmed
                              ? Icons.check_circle
                              : (booking.isCancelled
                                  ? Icons.cancel
                                  : Icons.hourglass_top_rounded),
                          color: booking.statusColor,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            booking.isConfirmed
                                ? 'Booking Confirmed!\nPresent this voucher on your departure date.'
                                : (booking.isCancelled
                                    ? 'Booking Cancelled (${booking.statusText}).'
                                    : (booking.hasPaymentSlip
                                        ? 'Booking Submitted & Payment Slip Received!\nOur admin team will verify and confirm your seat shortly.'
                                        : 'Booking Submitted Successfully!\nPlease complete payment within 2 hours to confirm your seat.')),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: booking.isConfirmed
                                  ? const Color(0xFF026C51)
                                  : (booking.isCancelled
                                      ? Colors.red.shade800
                                      : Colors.brown.shade800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Voucher Document Card
                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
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
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          'Phone: (+95) 9-1234-5678 | Email: contact@tripbookingplatform.com',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const Divider(height: 28),

                        // Voucher Number & Status Badge
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Text(
                                'Booking ID: #BK${booking.id}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: booking.statusColor.withAlpha(25),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  booking.statusText,
                                  style: TextStyle(
                                    color: booking.statusColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Booking Breakdown Table
                        _buildRow('Tourist Name', booking.name),
                        _buildRow('Phone', booking.phone),
                        _buildRow('Email', booking.email),
                        _buildRow('Tour Package', booking.packageName),
                        _buildRow(
                          'Departure Date',
                          Formatters.formatDateString(booking.departureDate),
                        ),
                        _buildRow(
                          'Return Date',
                          Formatters.formatDateString(booking.arrivalDate),
                        ),
                        _buildRow('Tourists', '${booking.quantity} Person(s)'),
                        if (booking.paymentMethod != null &&
                            booking.paymentMethod!.isNotEmpty)
                          _buildRow('Payment Method', booking.paymentMethod!),
                        _buildRow(
                          'Package Price',
                          Formatters.formatCurrency(booking.price),
                        ),
                        if (booking.carPrice > 0)
                          _buildRow(
                            'Vehicle Price',
                            Formatters.formatCurrency(booking.carPrice),
                          ),
                        const Divider(height: 20),
                        _buildRow(
                          'Total Amount',
                          Formatters.formatCurrency(booking.totalPrice),
                          isTotal: true,
                        ),

                        const Divider(height: 28),

                        // Payment Slip Preview OR Payment QR Instructions
                        if (booking.hasPaymentSlip) ...[
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long_rounded,
                                color: Color(0xFF06D6A0),
                                size: 20,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Customer Attached Payment Slip',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              constraints: const BoxConstraints(maxHeight: 300),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: InteractiveViewer(
                                minScale: 0.8,
                                maxScale: 4.0,
                                child: Image.network(
                                  booking.resolvedPaymentSlipUrl!,
                                  fit: BoxFit.contain,
                                  loadingBuilder: (context, child, progress) {
                                    if (progress == null) return child;
                                    return const SizedBox(
                                      height: 160,
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'Payment slip could not be loaded.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Pinch or scroll to zoom payment slip',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ] else if (widget.isAdminView) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 18,
                                  color: Colors.grey.shade600,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'No payment slip attached by customer yet.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          const Text(
                            'Scan KBZ Pay to Transfer',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 12),
                          QrImageView(
                            data:
                                'kbzpay://pay?amount=${booking.totalPrice}&orderId=${booking.id}',
                            version: QrVersions.auto,
                            size: 160.0,
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Payment Accounts:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  '• KBZPay / WavePay: 09790663667 (U Naing Paing Oo)',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const Text(
                                  '• KBZ Mobile Banking: 07330107300878201',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Upload your transfer slip below or send via Viber to 09790663667 for verification.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.blueGrey.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (booking.isPending) ...[
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: OutlinedButton.icon(
                                onPressed:
                                    _isUploadingSlip ? null : _uploadSlipLater,
                                icon: _isUploadingSlip
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.cloud_upload_outlined),
                                label: Text(
                                  _isUploadingSlip
                                      ? 'Uploading Payment Slip...'
                                      : 'Upload Payment Slip Now',
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            '*Please complete payment within 2 hours of booking.',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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
                      if (widget.isAdminView) {
                        Navigator.pop(context);
                      } else {
                        Navigator.popUntil(context, (route) => route.isFirst);
                      }
                    },
                    icon: Icon(
                      widget.isAdminView ? Icons.arrow_back : Icons.home,
                    ),
                    label: Text(
                      widget.isAdminView ? 'Back to Bookings' : 'Back to Home',
                    ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isTotal ? AppTheme.textPrimary : Colors.grey.shade700,
              fontSize: isTotal ? 15 : 13,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: isTotal
                ? Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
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
                    ),
                  )
                : Text(
                    value,
                    textAlign: TextAlign.right,
                    maxLines: 2,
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
