import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/model_labels.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/voucher_pdf.dart';
import '../../../data/models/home_config_model.dart';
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
  bool _isSavingPdf = false;
  bool _isUploadingBalance = false;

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
          SnackBar(
            content: Text(context.tr('trips.voucher.slip_uploaded')),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('trips.voucher.slip_upload_failed', {'error': '$e'}))),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingSlip = false);
    }
  }

  Future<void> _saveVoucherPdf() async {
    if (_isSavingPdf) return;
    setState(() => _isSavingPdf = true);
    try {
      final agency =
          ref.read(homeConfigProvider).valueOrNull ?? HomeConfigModel.defaults();
      await VoucherPdf.saveOrShare(_booking, agency);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('trips.voucher.pdf_failed', {'error': '$e'})),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    final agency =
        ref.watch(homeConfigProvider).valueOrNull ?? HomeConfigModel.defaults();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('trips.voucher.title')),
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
                          ? context.tintBg(Colors.green)
                          : (booking.isCancelled
                              ? context.tintBg(Colors.red)
                              : context.tintBg(Colors.amber)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: booking.isConfirmed
                            ? context.tintBorder(Colors.green)
                            : (booking.isCancelled
                                ? context.tintBorder(Colors.red)
                                : context.tintBorder(Colors.amber)),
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
                                ? context.tr('trips.voucher.banner_confirmed')
                                : (booking.isCancelled
                                    ? context.tr('trips.voucher.banner_cancelled', {'status': bookingStatusLabel(context, booking)})
                                    : (booking.hasPaymentSlip
                                        ? context.tr('trips.voucher.banner_slip')
                                        : context.tr('trips.voucher.banner_submitted'))),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: booking.isConfirmed
                                  ? context.tintText(Colors.green)
                                  : (booking.isCancelled
                                      ? context.tintText(Colors.red)
                                      : (context.isDark
                                          ? Colors.amber.shade200
                                          : Colors.brown.shade800)),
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
                          agency.agencyName.toUpperCase(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          agency.agencyAddress,
                          style: TextStyle(
                            fontSize: 11,
                            color: context.textMuted,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          context.tr('trips.voucher.contact', {'phone': agency.agencyPhone, 'email': agency.agencyEmail}),
                          style: TextStyle(
                            fontSize: 11,
                            color: context.textMuted,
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
                                context.tr('trips.voucher.booking_id', {'id': '${booking.id}'}),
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
                                  bookingStatusLabel(context, booking),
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
                        _buildRow(context.tr('trips.voucher.tourist_name'), booking.name),
                        _buildRow(context.tr('trips.voucher.phone'), booking.phone),
                        _buildRow(context.tr('trips.voucher.email'), booking.email),
                        _buildRow(context.tr('trips.voucher.package'), booking.packageName),
                        _buildRow(
                          context.tr('trips.voucher.departure'),
                          Formatters.formatDateString(booking.departureDate),
                        ),
                        _buildRow(
                          context.tr('trips.voucher.return'),
                          Formatters.formatDateString(booking.arrivalDate),
                        ),
                        _buildRow(
                          context.tr('trips.voucher.tourists'),
                          context.tr('trips.voucher.persons', {'count': '${booking.quantity}'}),
                        ),
                        if (booking.hasVehicle)
                          _buildRow(context.tr('trips.voucher.transport'), booking.vehicleName!),
                        if (booking.hasSelectedSeats)
                          _buildRow(context.tr('trips.voucher.seats'), booking.formattedSeats),
                        if (booking.hasHotel)
                          _buildRow(
                            context.tr('trips.voucher.hotel'),
                            '${booking.hotelName}${booking.hotelRoomType != null ? ' (${booking.hotelRoomType})' : ''}',
                          ),
                        if (booking.paymentMethod != null &&
                            booking.paymentMethod!.isNotEmpty)
                          _buildRow(context.tr('trips.voucher.payment_method'), booking.paymentMethod!),
                        _buildRow(
                          context.tr('trips.voucher.package_price'),
                          Formatters.formatCurrency(booking.price),
                        ),
                        if (booking.carPrice > 0)
                          _buildRow(
                            context.tr('trips.voucher.vehicle_price'),
                            Formatters.formatCurrency(booking.carPrice),
                          ),
                        if (booking.hotelPrice > 0)
                          _buildRow(
                            context.tr('trips.voucher.hotel_upgrade'),
                            '+${Formatters.formatCurrency(booking.hotelPrice)}',
                          ),
                        const Divider(height: 20),
                        _buildRow(
                          context.tr('trips.voucher.total'),
                          Formatters.formatCurrency(booking.totalPrice),
                          isTotal: true,
                        ),

                        if (booking.isAdvance) _buildAdvanceSection(booking),

                        const Divider(height: 28),

                        // Payment Slip Preview OR Payment QR Instructions
                        if (booking.hasPaymentSlip) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.receipt_long_rounded,
                                color: Color(0xFF06D6A0),
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.isAdminView
                                    ? context.tr('trips.voucher.slip_admin')
                                    : context.tr('trips.voucher.slip_you'),
                                style: const TextStyle(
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
                                color: context.subtleFill,
                                border: Border.all(color: context.borderColor),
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
                                      Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Text(
                                      context.tr('trips.voucher.slip_load_error'),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.tr('trips.voucher.slip_zoom'),
                            style: TextStyle(
                              fontSize: 11,
                              color: context.textMuted,
                            ),
                          ),
                        ] else if (widget.isAdminView) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: context.subtleFill,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: context.borderColor),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 18,
                                  color: context.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    context.tr('trips.voucher.no_slip'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Text(
                            context.tr('trips.voucher.scan_kbz'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 12),
                          QrImageView(
                            data:
                                'kbzpay://pay?amount=${booking.amountDueNow}&orderId=${booking.id}',
                            version: QrVersions.auto,
                            size: 160.0,
                            backgroundColor: Colors.white,
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.subtleFill,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('trips.voucher.accounts_title'),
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
                                  context.tr('trips.voucher.viber_hint'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: context.tintText(Colors.blueGrey),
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
                                      ? context.tr('trips.voucher.uploading_slip')
                                      : context.tr('trips.voucher.upload_slip_now'),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            context.tr('trips.voucher.pay_within'),
                            style: TextStyle(
                              color: context.tintText(Colors.red),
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

                // Save Voucher as PDF (confirmed bookings, customer app only)
                if (booking.isConfirmed && !widget.isAdminView) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isSavingPdf ? null : _saveVoucherPdf,
                      icon: _isSavingPdf
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.picture_as_pdf_outlined),
                      label: Text(
                        _isSavingPdf
                            ? context.tr('trips.voucher.preparing_pdf')
                            : context.tr('trips.voucher.save_pdf'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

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
                      widget.isAdminView
                          ? context.tr('trips.voucher.back_bookings')
                          : context.tr('trips.voucher.back_home'),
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

  Future<void> _uploadBalanceSlip() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;

      setState(() => _isUploadingBalance = true);
      final bytes = await file.readAsBytes();
      final url = await ref.read(bookingRepositoryProvider).uploadBalanceSlip(
            bookingId: _booking.id,
            slipBytes: bytes,
            originalName: file.name,
          );

      if (url != null && mounted) {
        setState(() {
          _booking = _booking.copyWith(balanceSlipUrl: url);
        });
        ref.read(myBookingsProvider.notifier).loadBookings();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('trips.voucher.balance_uploaded')),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('trips.voucher.balance_failed', {'error': '$e'}))),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingBalance = false);
    }
  }

  Widget _buildSlipImage(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 240),
        width: double.infinity,
        decoration: BoxDecoration(
          color: context.subtleFill,
          border: Border.all(color: context.borderColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: Image.network(
            url,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.tr('trips.voucher.slip_short_error'),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAdvanceSection(BookingModel booking) {
    final dueText = booking.balanceDueDate == null
        ? '-'
        : Formatters.formatDateString(booking.balanceDueDate);
    final overdue = booking.isBalanceOverdue;
    final payLabel = paymentStatusLabel(context, booking);
    final statusColor = booking.isFullyPaid
        ? const Color(0xFF028A66)
        : (overdue ? Colors.red.shade700 : Colors.amber.shade800);
    final showPaidRows = booking.isDepositPaid || booking.paidAmount > 0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.isDark
            ? context.tintBg(Colors.blue)
            : Colors.blue.shade50.withAlpha(140),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.tintBorder(Colors.blue)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.savings_outlined,
                  size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr('trips.voucher.advance_title'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              if (payLabel != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(28),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    payLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _buildRow(context.tr('trips.voucher.deposit'), Formatters.formatCurrency(booking.advanceAmount)),
          if (showPaidRows) ...[
            _buildRow(
              context.tr('trips.voucher.paid_so_far'),
              Formatters.formatCurrency(booking.paidAmount),
            ),
            _buildRow(
              context.tr('trips.voucher.balance_remaining'),
              Formatters.formatCurrency(booking.remainingBalance),
            ),
          ] else
            _buildRow(
              context.tr('trips.voucher.balance_after_deposit'),
              Formatters.formatCurrency(booking.balanceAfterDeposit),
            ),
          if (!booking.isFullyPaid && !booking.isCancelled)
            _buildRow(context.tr('trips.voucher.balance_due_date'), dueText),
          const SizedBox(height: 6),
          if (booking.isPending && !widget.isAdminView)
            Text(
              context.tr('trips.voucher.transfer_deposit', {'amount': Formatters.formatCurrency(booking.advanceAmount)}),
              style: TextStyle(fontSize: 12, color: context.tintText(Colors.blueGrey)),
            ),
          if (overdue)
            Text(
              widget.isAdminView
                  ? context.tr('trips.voucher.overdue_admin')
                  : context.tr('trips.voucher.overdue_customer'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.tintText(Colors.red),
              ),
            ),

          // Customer: upload the balance slip once the deposit is verified
          if (!widget.isAdminView &&
              booking.isConfirmed &&
              !booking.isFullyPaid) ...[
            const SizedBox(height: 10),
            if (booking.hasBalanceSlip) ...[
              Text(
                context.tr('trips.voucher.balance_slip_waiting'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.tintText(Colors.green),
                ),
              ),
              const SizedBox(height: 8),
              _buildSlipImage(booking.resolvedBalanceSlipUrl!),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _isUploadingBalance ? null : _uploadBalanceSlip,
                icon: _isUploadingBalance
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(
                  _isUploadingBalance
                      ? context.tr('trips.voucher.uploading_balance')
                      : (booking.hasBalanceSlip
                          ? context.tr('trips.voucher.replace_balance')
                          : context.tr('trips.voucher.upload_balance')),
                ),
              ),
            ),
          ],

          // Admin: show the customer's balance slip
          if (widget.isAdminView && booking.hasBalanceSlip) ...[
            const SizedBox(height: 10),
            Text(
              context.tr('trips.voucher.customer_balance_slip'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            _buildSlipImage(booking.resolvedBalanceSlipUrl!),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isTotal = false}) {    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isTotal ? context.textPrimary : context.textMuted,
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
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: context.textPrimary,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
