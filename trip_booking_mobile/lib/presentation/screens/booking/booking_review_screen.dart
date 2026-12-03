import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/advance_payment.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../state/providers.dart';
import 'voucher_screen.dart';

class BookingReviewScreen extends ConsumerStatefulWidget {
  final BookingModel booking;
  final String? vehicleName;
  final AdvancePaymentRule? advanceRule;

  const BookingReviewScreen({
    super.key,
    required this.booking,
    this.vehicleName,
    this.advanceRule,
  });

  @override
  ConsumerState<BookingReviewScreen> createState() =>
      _BookingReviewScreenState();
}

class _PaymentOption {
  final String id;
  final String labelKey;
  final String subtitleKey;
  final IconData icon;
  final Color color;
  final String? accountName;
  final String? accountNumber;
  final bool showsQr;

  const _PaymentOption({
    required this.id,
    required this.labelKey,
    required this.subtitleKey,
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
      labelKey: 'booking.pay_kbzpay_label',
      subtitleKey: 'booking.pay_kbzpay_sub',
      icon: Icons.qr_code_2_rounded,
      color: Color(0xFF0055A5),
      accountName: 'U Naing Paing Oo',
      accountNumber: '09790663667',
      showsQr: true,
    ),
    _PaymentOption(
      id: 'WavePay',
      labelKey: 'booking.pay_wavepay_label',
      subtitleKey: 'booking.pay_wavepay_sub',
      icon: Icons.account_balance_wallet_rounded,
      color: Color(0xFFF5A623),
      accountName: 'U Naing Paing Oo',
      accountNumber: '09790663667',
    ),
    _PaymentOption(
      id: 'KBZ Mobile Banking',
      labelKey: 'booking.pay_kbz_label',
      subtitleKey: 'booking.pay_kbz_sub',
      icon: Icons.account_balance_rounded,
      color: Color(0xFF028A66),
      accountName: 'U Naing Paing Oo',
      accountNumber: '07330107300878201',
    ),
    _PaymentOption(
      id: 'Pay Later',
      labelKey: 'booking.pay_later_label',
      subtitleKey: 'booking.pay_later_sub',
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
  bool _payAdvance = false;

  AdvancePaymentRule? get _rule => widget.advanceRule;

  bool get _useAdvance => _payAdvance && _rule != null;

  int get _payNowAmount =>
      _useAdvance ? _rule!.amount : widget.booking.totalPrice;

  String get _balanceDueDate => _rule!.balanceDueDateFor(
    DateTime.tryParse(widget.booking.departureDate) ?? DateTime.now(),
  );

  BookingModel _bookingToSubmit() {
    if (!_useAdvance) return widget.booking;
    return widget.booking.copyWith(
      paymentType: 'advance',
      advanceAmount: _rule!.amount,
      paidAmount: 0,
      balanceDueDate: _balanceDueDate,
    );
  }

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
        SnackBar(
          content: Text(context.tr('booking.slip_error', {'error': '$e'})),
        ),
      );
    }
  }

  Future<void> _copyAccountNumber(String accountNumber) async {
    await Clipboard.setData(ClipboardData(text: accountNumber));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.tr('booking.copied_account', {'number': accountNumber}),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitBooking() async {
    if (!_termsAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('booking.agree_terms'))),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final submittedBooking = await ref
          .read(bookingRepositoryProvider)
          .submitBookingWithPayment(
            booking: _bookingToSubmit(),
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
    } on SeatAlreadyTakenException catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.event_seat_outlined, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(child: Text(ctx.tr('booking.seat_unavailable_title'))),
              ],
            ),
            content: Text(e.toString()),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: Text(ctx.tr('booking.choose_another_seat')),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('booking.submit_error', {'error': '$e'})),
          ),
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
      appBar: AppBar(title: Text(context.tr('booking.review_payment'))),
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
                  context.tr('booking.review_section1'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.tintBorder(Colors.blue)),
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
                                    color: context.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _buildSummaryRow(
                        context.tr('booking.lead_tourist'),
                        booking.name,
                      ),
                      _buildSummaryRow(
                        context.tr('booking.phone'),
                        booking.phone,
                      ),
                      _buildSummaryRow(
                        context.tr('booking.email'),
                        booking.email,
                      ),
                      _buildSummaryRow(
                        context.tr('booking.tourists'),
                        context.tr('booking.persons', {
                          'n': '${booking.quantity}',
                        }),
                      ),
                      if (booking.carPrice > 0)
                        _buildSummaryRow(
                          context.tr('booking.private_vehicle'),
                          widget.vehicleName != null &&
                                  widget.vehicleName!.isNotEmpty
                              ? '${widget.vehicleName} (${Formatters.formatCurrency(booking.carPrice)})'
                              : Formatters.formatCurrency(booking.carPrice),
                        )
                      else if (booking.hasVehicle)
                        _buildSummaryRow(
                          context.tr('booking.express_coach_row'),
                          booking.vehicleName!,
                        ),
                      if (booking.hasSelectedSeats)
                        _buildSummaryRow(
                          context.tr('booking.express_seat_label'),
                          booking.formattedSeats,
                        ),
                      if (booking.hasHotel)
                        _buildSummaryRow(
                          context.tr('booking.selected_hotel'),
                          '${booking.hotelName}${booking.hotelRoomType != null ? ' (${booking.hotelRoomType})' : ''}'
                          '${booking.hotelPrice > 0 ? ' • +${Formatters.formatCurrency(booking.hotelPrice)}' : ' • ${context.tr('booking.included')}'}',
                        ),
                      if (booking.message != null &&
                          booking.message!.trim().isNotEmpty)
                        _buildSummaryRow(
                          context.tr('booking.special_requests'),
                          booking.message!.trim(),
                        ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.tr('booking.total_amount'),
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
                if (_rule != null) ...[
                  Text(
                    context.tr('booking.payment_plan'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildPlanOption(
                    title: context.tr('booking.pay_in_full'),
                    subtitle: context.tr('booking.pay_full_sub', {
                      'amount': Formatters.formatCurrency(booking.totalPrice),
                    }),
                    selected: !_payAdvance,
                    onTap: () => setState(() => _payAdvance = false),
                  ),
                  const SizedBox(height: 8),
                  _buildPlanOption(
                    title: context.tr('booking.pay_advance'),
                    subtitle: context.tr('booking.pay_advance_sub', {
                      'amount': Formatters.formatCurrency(_rule!.amount),
                      'balance': Formatters.formatCurrency(
                        _rule!.balanceFor(booking.totalPrice),
                      ),
                      'date': Formatters.formatDateString(_balanceDueDate),
                    }),
                    selected: _payAdvance,
                    onTap: () => setState(() => _payAdvance = true),
                  ),
                  const SizedBox(height: 24),
                ],

                Text(
                  context.tr('booking.section_payment_method'),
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
                              : context.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? opt.color : context.borderColor,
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
                                      : context.textMuted,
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
                              context.tr(opt.labelKey),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isSelected
                                    ? opt.color
                                    : context.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.tr(opt.subtitleKey),
                              style: TextStyle(
                                fontSize: 11,
                                color: context.textMuted,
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
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(option.icon, color: option.color, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              context.tr('booking.transfer_details', {
                                'method': context.tr(option.labelKey),
                              }),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withAlpha(14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _useAdvance
                                    ? context.tr('booking.deposit_now')
                                    : context.tr('booking.amount_now'),
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                Formatters.formatCurrency(_payNowAmount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (option.showsQr) ...[
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: context.borderColor),
                              ),
                              child: QrImageView(
                                data:
                                    'kbzpay://pay?amount=$_payNowAmount&pkg=${booking.packageId}',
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
                              color: context.subtleFill,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: context.borderColor),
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
                                          color: context.textMuted,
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
                                  label: Text(
                                    context.tr('booking.copy'),
                                    style: const TextStyle(fontSize: 12),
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
                        Text(
                          context.tr('booking.upload_slip_title'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.tr('booking.upload_slip_hint'),
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textMuted,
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
                                color: context.subtleFill,
                                border: Border.all(
                                  color: Colors.green.shade300,
                                ),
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
                                label: Text(context.tr('booking.change')),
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
                                label: Text(
                                  context.tr('booking.remove'),
                                  style: const TextStyle(color: Colors.red),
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
                                color: context.isDark
                                    ? context.tintBg(Colors.blue)
                                    : Colors.blue.shade50.withAlpha(120),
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
                                  Text(
                                    context.tr('booking.tap_upload'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    context.tr('booking.supports_jpg'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: context.textMuted,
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
                      color: context.tintBg(Colors.blue),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: context.tintBorder(Colors.blue),
                      ),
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
                            context.tr('booking.pay_later_info'),
                            style: TextStyle(
                              fontSize: 12,
                              color: context.textPrimary,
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
                  context.tr('booking.section_terms'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Material(
                  color: context.tintBg(Colors.amber),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: context.tintBorder(Colors.amber)),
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
                                  context.tr('booking.policy_title'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: context.tintText(Colors.brown),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              [
                                '• ${context.tr('booking.policy_1')}',
                                '• ${context.tr('booking.policy_2')}',
                                '• ${context.tr('booking.policy_3')}',
                                '• ${context.tr('booking.policy_4')}',
                                if (_useAdvance)
                                  '• ${context.tr('booking.policy_advance', {'balance': Formatters.formatCurrency(_rule!.balanceFor(booking.totalPrice)), 'date': Formatters.formatDateString(_balanceDueDate)})}',
                              ].join('\n'),
                              style: TextStyle(
                                fontSize: 12,
                                color: context.tintText(Colors.brown),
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
                        title: Text(
                          context.tr('booking.terms_checkbox'),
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
                          ? context.tr('booking.submitting')
                          : context.tr('booking.confirm_generate'),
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

  Widget _buildPlanOption({
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withAlpha(18)
              : context.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primary : context.borderColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppTheme.primary : context.textFaint,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: selected ? AppTheme.primary : context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: context.textMuted),
                  ),
                ],
              ),
            ),
          ],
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
              style: TextStyle(fontSize: 13, color: context.textMuted),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
