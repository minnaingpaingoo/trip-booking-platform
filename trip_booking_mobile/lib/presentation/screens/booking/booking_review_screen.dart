import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking_model.dart';
import '../../../state/providers.dart';
import 'voucher_screen.dart';

class BookingReviewScreen extends ConsumerStatefulWidget {
  final BookingModel booking;
  final String? vehicleName;

  const BookingReviewScreen({
    super.key,
    required this.booking,
    this.vehicleName,
  });

  @override
  ConsumerState<BookingReviewScreen> createState() =>
      _BookingReviewScreenState();
}

class _PaymentOption {
  final String id;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String? accountName;
  final String? accountNumber;
  final bool showsQr;

  const _PaymentOption({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.accountName,
    this.accountNumber,
    this.showsQr = false,
  });
}

class _BookingReviewScreenState extends ConsumerState<BookingReviewScreen> {
  static const List<_PaymentOption> _paymentOptions = [
    _PaymentOption(
      id: 'KBZPay',
      label: 'KBZPay',
      subtitle: 'Instant QR / Mobile transfer',
      icon: Icons.qr_code_2_rounded,
      color: Color(0xFF0055A5),
      accountName: 'U Naing Paing Oo',
      accountNumber: '09790663667',
      showsQr: true,
    ),
    _PaymentOption(
      id: 'WavePay',
      label: 'WavePay',
      subtitle: 'Wave Money mobile wallet',
      icon: Icons.account_balance_wallet_rounded,
      color: Color(0xFFF5A623),
      accountName: 'U Naing Paing Oo',
      accountNumber: '09790663667',
    ),
    _PaymentOption(
      id: 'KBZ Mobile Banking',
      label: 'KBZ Bank',
      subtitle: 'Direct bank account transfer',
      icon: Icons.account_balance_rounded,
      color: Color(0xFF028A66),
      accountName: 'U Naing Paing Oo',
      accountNumber: '07330107300878201',
    ),
    _PaymentOption(
      id: 'Pay Later',
      label: 'Pay Within 2 Hrs',
      subtitle: 'Reserve now & upload slip later',
      icon: Icons.schedule_rounded,
      color: Color(0xFF64748B),
    ),
  ];

  final ImagePicker _picker = ImagePicker();

  String _selectedPaymentId = 'KBZPay';
  Uint8List? _slipBytes;
  String? _slipFileName;
  bool _termsAccepted = false;
  bool _isSubmitting = false;

  _PaymentOption get _activeOption => _paymentOptions.firstWhere(
        (opt) => opt.id == _selectedPaymentId,
        orElse: () => _paymentOptions.first,
      );

  bool get _isPayNowMethod => _selectedPaymentId != 'Pay Later';

  Future<void> _pickPaymentSlip() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _slipBytes = bytes;
        _slipFileName = file.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select payment slip: $e')),
      );
    }
  }

  Future<void> _copyAccountNumber(String accountNumber) async {
    await Clipboard.setData(ClipboardData(text: accountNumber));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied account number: $accountNumber'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitBooking() async {
    if (!_termsAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please agree to the Travel & Cancellation Terms to continue.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final submittedBooking = await ref
          .read(bookingRepositoryProvider)
          .submitBookingWithPayment(
            booking: widget.booking,
            paymentMethod: _selectedPaymentId,
            termsAccepted: _termsAccepted,
            paymentSlipBytes: _isPayNowMethod ? _slipBytes : null,
            paymentSlipFileName: _isPayNowMethod ? _slipFileName : null,
          );

      if (mounted) {
        ref.read(myBookingsProvider.notifier).loadBookings();

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VoucherScreen(booking: submittedBooking),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting booking: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final option = _activeOption;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Review & Payment'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ======================================================
                // 1. BOOKING REVIEW SUMMARY
                // ======================================================
                Text(
                  '1. Review Booking Summary',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.blue.shade100),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(8),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withAlpha(20),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.luggage_rounded,
                              color: AppTheme.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  booking.packageName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${Formatters.formatDateString(booking.departureDate)} → ${Formatters.formatDateString(booking.arrivalDate)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _buildSummaryRow('Lead Tourist', booking.name),
                      _buildSummaryRow('Phone', booking.phone),
                      _buildSummaryRow('Email', booking.email),
                      _buildSummaryRow(
                        'Tourists',
                        '${booking.quantity} Person(s)',
                      ),
                      if (booking.carPrice > 0)
                        _buildSummaryRow(
                          'Private Vehicle',
                          widget.vehicleName != null &&
                                  widget.vehicleName!.isNotEmpty
                              ? '${widget.vehicleName} (${Formatters.formatCurrency(booking.carPrice)})'
                              : Formatters.formatCurrency(booking.carPrice),
                        ),
                      if (booking.message != null &&
                          booking.message!.trim().isNotEmpty)
                        _buildSummaryRow(
                          'Special Requests',
                          booking.message!.trim(),
                        ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                Formatters.formatCurrency(booking.totalPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ======================================================
                // 2. PAYMENT METHOD SELECTION
                // ======================================================
                Text(
                  '2. Select Payment Method',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _paymentOptions.map((opt) {
                    final isSelected = opt.id == _selectedPaymentId;
                    return InkWell(
                      onTap: () => setState(() => _selectedPaymentId = opt.id),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 162,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? opt.color.withAlpha(18)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? opt.color : Colors.grey.shade300,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  opt.icon,
                                  color: isSelected
                                      ? opt.color
                                      : Colors.grey.shade700,
                                  size: 20,
                                ),
                                const Spacer(),
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle,
                                    color: opt.color,
                                    size: 18,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              opt.label,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isSelected
                                    ? opt.color
                                    : AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              opt.subtitle,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                // Payment Transfer Details & Slip Upload
                if (_isPayNowMethod)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(option.icon, color: option.color, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              '${option.label} Transfer Details',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (option.showsQr) ...[
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: QrImageView(
                                data:
                                    'kbzpay://pay?amount=${booking.totalPrice}&pkg=${booking.packageId}',
                                version: QrVersions.auto,
                                size: 148,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        if (option.accountNumber != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        option.accountName ??
                                            'Trip Booking Platform',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        option.accountNumber!,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _copyAccountNumber(option.accountNumber!),
                                  icon: const Icon(Icons.copy, size: 15),
                                  label: const Text(
                                    'Copy',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: const Size(0, 34),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 16),

                        // Upload Payment Receipt / Slip
                        const Text(
                          'Upload Payment Transfer Slip (Optional)',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Attach your transfer screenshot for faster confirmation by our admin team.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 10),

                        if (_slipBytes != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              constraints: const BoxConstraints(maxHeight: 240),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                border: Border.all(color: Colors.green.shade300),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Image.memory(
                                _slipBytes!,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                size: 16,
                                color: Color(0xFF06D6A0),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _slipFileName ?? 'payment_slip.jpg',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _pickPaymentSlip,
                                icon: const Icon(Icons.swap_horiz, size: 16),
                                label: const Text('Change'),
                              ),
                              TextButton.icon(
                                onPressed: () => setState(() {
                                  _slipBytes = null;
                                  _slipFileName = null;
                                }),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 16,
                                  color: Colors.red,
                                ),
                                label: const Text(
                                  'Remove',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          InkWell(
                            onTap: _pickPaymentSlip,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 22,
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50.withAlpha(120),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppTheme.primary.withAlpha(100),
                                  width: 1.2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.cloud_upload_outlined,
                                    size: 32,
                                    color: AppTheme.primary,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Tap to Upload Payment Screenshot',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Supports JPG, PNG screenshots from KBZPay, WavePay, or Bank app',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: AppTheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Your reservation will be created as Pending Confirmation. Please transfer via KBZPay, WavePay, or KBZ Bank within 2 hours using the details on your booking voucher.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blueGrey.shade800,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                // ======================================================
                // 3. TRAVEL TERMS & CANCELLATION POLICY
                // ======================================================
                Text(
                  '3. Terms & Confirmation',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 10),
                Material(
                  color: Colors.amber.shade50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: Colors.amber.shade200),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.verified_user_outlined,
                                  color: Colors.orange,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Travel & Cancellation Policy',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.brown.shade900,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '• Tourist count follows your selected tour limit or Family Tour vehicle capacity.\n'
                              '• Free cancellation is available while status is Pending Confirmation.\n'
                              '• Payment should be completed within 2 hours to secure your seats.\n'
                              '• Please bring valid NRC or Passport on departure day.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.brown.shade800,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      CheckboxListTile(
                        value: _termsAccepted,
                        onChanged: (val) =>
                            setState(() => _termsAccepted = val ?? false),
                        activeColor: AppTheme.primary,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        title: const Text(
                          'I have reviewed my booking details and agree to the Travel & Cancellation Terms.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ======================================================
                // 4. CONFIRM & SUBMIT BUTTON
                // ======================================================
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _submitBooking,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(
                      _isSubmitting
                          ? 'Submitting Booking...'
                          : 'Confirm & Generate Voucher',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
