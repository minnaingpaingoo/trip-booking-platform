import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../state/admin_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/booking_model.dart';
import '../../booking/voucher_screen.dart';

class AdminBookingsView extends ConsumerStatefulWidget {
  const AdminBookingsView({super.key});

  @override
  ConsumerState<AdminBookingsView> createState() => _AdminBookingsViewState();
}

class _AdminBookingsViewState extends ConsumerState<AdminBookingsView> {
  final _searchController = TextEditingController();
  int _statusFilter = -1; // -1: All, 0: Pending, 1: Confirmed, 2: Cancelled

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(adminBookingsProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    return Padding(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title & Refresh
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bookings Management',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                  ),
                  Text(
                    'Review, confirm, or cancel tourist package reservations',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => ref.read(adminBookingsProvider.notifier).loadBookings(),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Refresh'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Filters Bar (Search & Status Filter Chips)
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Search Box
                  SizedBox(
                    width: isWide ? 320 : double.infinity,
                    height: 42,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search by tourist, phone, package...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        isDense: true,
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                    ),
                  ),

                  // Filter Chips
                  _buildFilterChip('All Bookings', -1),
                  _buildFilterChip('Pending Approval', 0, color: Colors.amber.shade700),
                  _buildFilterChip('Confirmed', 1, color: const Color(0xFF06D6A0)),
                  _buildFilterChip('Cancelled', 2, color: Colors.red.shade400),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Bookings List
          Expanded(
            child: bookingsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (bookings) {
                // Apply filters
                var filtered = bookings;
                if (_statusFilter != -1) {
                  filtered = filtered.where((b) => b.status == _statusFilter).toList();
                }
                final query = _searchController.text.trim().toLowerCase();
                if (query.isNotEmpty) {
                  filtered = filtered.where((b) {
                    return b.name.toLowerCase().contains(query) ||
                        b.phone.toLowerCase().contains(query) ||
                        b.email.toLowerCase().contains(query) ||
                        b.packageName.toLowerCase().contains(query) ||
                        b.id.toString().contains(query);
                  }).toList();
                }

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        const Text('No bookings match your current filter.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final b = filtered[i];
                    return _buildBookingCard(b, isWide);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int statusVal, {Color? color}) {
    final isSelected = _statusFilter == statusVal;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _statusFilter = statusVal);
      },
      selectedColor: color?.withAlpha(40) ?? AppTheme.primary.withAlpha(40),
      labelStyle: TextStyle(
        color: isSelected ? (color ?? AppTheme.primary) : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildBookingCard(BookingModel b, bool isWide) {
    Color badgeColor;
    String badgeText;
    switch (b.status) {
      case 1:
        badgeColor = const Color(0xFF06D6A0);
        badgeText = 'Confirmed';
        break;
      case 2:
        badgeColor = Colors.red.shade400;
        badgeText = b.cancelBy == 'u' ? 'Cancelled by Customer' : 'Cancelled';
        break;
      default:
        badgeColor = Colors.amber.shade700;
        badgeText = 'Pending Approval';
    }

    return LayoutBuilder(builder: (layoutContext, constraints) {
      final isCompact = constraints.maxWidth < 650;

      final touristInfo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${b.name} (${b.quantity} People)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.phone, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(b.phone, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.email, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(b.email, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Departure: ${b.departureDate}  ➔  Arrival: ${b.arrivalDate}',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (b.hasVehicle || b.hasSelectedSeats) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (b.hasVehicle)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.directions_bus_outlined,
                        size: 14,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        b.vehicleName!,
                        style: TextStyle(
                          color: Colors.grey.shade800,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                if (b.hasSelectedSeats)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Text(
                      'Seats: ${b.formattedSeats}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (b.hasHotel) ...[
            const SizedBox(height: 5),
            Row(
              children: [
                const Icon(
                  Icons.hotel_outlined,
                  size: 14,
                  color: Color(0xFF028A66),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Hotel: ${b.hotelName}${b.hotelRoomType != null ? ' (${b.hotelRoomType})' : ''}',
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (b.paymentMethod != null && b.paymentMethod!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.payment, size: 14, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text(
                  'Payment: ${b.paymentMethod!}',
                  style: TextStyle(
                    color: Colors.grey.shade800,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (b.hasPaymentSlip) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: const Text(
                      'Slip Uploaded',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF028A66),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      );

      final advanceColor = b.isFullyPaid
          ? const Color(0xFF028A66)
          : (b.isBalanceOverdue ? Colors.red.shade700 : Colors.amber.shade800);

      final pricingInfo = Column(
        crossAxisAlignment: isCompact ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Text(
            Formatters.formatCurrency(b.totalPrice),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primary),
          ),
          if (b.isAdvance) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: advanceColor.withAlpha(30),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Advance • ${b.paymentStatusText ?? ''}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: advanceColor,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Deposit: ${Formatters.formatCurrency(b.advanceAmount)} • Paid: ${Formatters.formatCurrency(b.paidAmount)}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            Text(
              'Balance: ${Formatters.formatCurrency(b.remainingBalance)}${!b.isFullyPaid && b.balanceDueDate != null ? ' • Due ${Formatters.formatDateString(b.balanceDueDate)}' : ''}',
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                    b.isBalanceOverdue ? FontWeight.bold : FontWeight.normal,
                color: b.isBalanceOverdue
                    ? Colors.red.shade700
                    : Colors.grey.shade600,
              ),
            ),
          ],
          if (b.carPrice > 0)            Text(
              'Incl. Vehicle: ${Formatters.formatCurrency(b.carPrice)}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          if (b.hotelPrice > 0)
            Text(
              'Incl. Hotel Upgrade: ${Formatters.formatCurrency(b.hotelPrice)}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          Text(
            'Booked: ${Formatters.formatDateString(b.bookingDate)}',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
          ),
        ],
      );

      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: ID, Package Name, Status
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('#${b.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      b.packageName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withAlpha(30),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),

              // Middle Grid / Info
              if (isCompact) ...[
                touristInfo,
                const SizedBox(height: 10),
                pricingInfo,
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: touristInfo),
                    const SizedBox(width: 16),
                    pricingInfo,
                  ],
                ),
              ],
              const SizedBox(height: 14),

              // Actions Bar with Wrap
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (b.hasPaymentSlip)
                          OutlinedButton.icon(
                            onPressed: () => _showPaymentSlipDialog(b),
                            icon: const Icon(Icons.receipt_outlined, size: 16, color: Colors.blue),
                            label: const Text('Payment Slip', style: TextStyle(fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                          ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => VoucherScreen(
                                  booking: b,
                                  isAdminView: true,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.receipt_long, size: 16),
                          label: const Text('Voucher', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                        ),
                        if (b.isAdvance && b.hasBalanceSlip)
                          OutlinedButton.icon(
                            onPressed: () => _showBalanceSlipDialog(b),
                            icon: const Icon(Icons.receipt_outlined, size: 16, color: Colors.orange),
                            label: const Text('Balance Slip', style: TextStyle(fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                          ),
                        if (b.isAdvance && b.isConfirmed && !b.isFullyPaid)
                          ElevatedButton.icon(
                            onPressed: () => _confirmMarkBalancePaid(b),
                            icon: const Icon(Icons.payments_outlined, size: 16),
                            label: const Text('Mark Balance Paid', style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        if (b.isPending)
                          ElevatedButton.icon(                            onPressed: () async {
                              await ref.read(adminBookingsProvider.notifier).confirmBooking(b.id);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Booking #${b.id} confirmed!')),
                                );
                              }
                            },
                            icon: const Icon(Icons.check, size: 16),
                            label: const Text('Confirm', style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF06D6A0),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        if (b.status != 2)
                          ElevatedButton.icon(
                            onPressed: () => _confirmCancelBooking(b),
                            icon: const Icon(Icons.close, size: 16),
                            label: const Text('Cancel', style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade400,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        IconButton(
                          tooltip: 'Delete Booking Record',
                          icon: const Icon(Icons.delete_outline, size: 20, color: Colors.grey),
                          onPressed: () => _confirmDeleteBooking(b),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }

  void _confirmMarkBalancePaid(BookingModel b) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark Balance as Paid?'),
        content: Text(
          'Confirm that you received the remaining ${Formatters.formatCurrency(b.remainingBalance)} for booking #${b.id} ("${b.name}"). The booking will be marked Fully Paid.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not Yet'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await ref
                  .read(adminBookingsProvider.notifier)
                  .markBalancePaid(b);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Booking #${b.id} marked as Fully Paid.'
                          : 'Could not update booking #${b.id}.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Yes, Fully Paid'),
          ),
        ],
      ),
    );
  }

  void _showBalanceSlipDialog(BookingModel b) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.receipt_outlined, color: AppTheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Balance Slip - #${b.id}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tourist: ${b.name}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Balance: ${Formatters.formatCurrency(b.remainingBalance)}',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 12),
              Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.grey.shade50,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.0,
                    child: Image.network(
                      b.resolvedBalanceSlipUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
                        child: Text('Balance slip could not be loaded'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (b.isConfirmed && !b.isFullyPaid)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _confirmMarkBalancePaid(b);
              },
              icon: const Icon(Icons.payments_outlined, size: 16),
              label: const Text('Mark Balance Paid'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showPaymentSlipDialog(BookingModel b) {    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.receipt_outlined, color: AppTheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Payment Slip - #${b.id}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tourist: ${b.name}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                '${b.isAdvance ? 'Deposit' : 'Amount'}: ${Formatters.formatCurrency(b.amountDueNow)}'
                '${b.paymentMethod != null && b.paymentMethod!.isNotEmpty ? ' • ${b.paymentMethod}' : ''}',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 12),
              Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.grey.shade50,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.0,
                    child: Image.network(
                      b.resolvedPaymentSlipUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
                        child: Text('Payment slip could not be loaded'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (b.isPending)
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await ref
                    .read(adminBookingsProvider.notifier)
                    .confirmBooking(b.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Booking #${b.id} confirmed!')),
                  );
                }
              },
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Confirm Booking'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF06D6A0),
                foregroundColor: Colors.white,
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _confirmCancelBooking(BookingModel b) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking?'),
        content: Text('Are you sure you want to cancel booking #${b.id} for "${b.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Keep Booking')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(adminBookingsProvider.notifier).cancelBooking(b.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Booking #${b.id} cancelled.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteBooking(BookingModel b) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Booking Record'),
          ],
        ),
        content: Text('Permanently delete booking #${b.id} from database? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(adminBookingsProvider.notifier).deleteBooking(b.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Booking #${b.id} deleted.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
  }
}
