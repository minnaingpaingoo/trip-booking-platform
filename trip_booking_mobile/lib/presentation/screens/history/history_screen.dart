import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../state/providers.dart';
import '../../../data/models/booking_model.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/model_labels.dart';
import '../booking/voucher_screen.dart';
import '../auth/login_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  /// Optional screen title (defaults to "My Trip Bookings").
  final String? title;

  /// Optional filter, used by Profile shortcuts (e.g. pending payments).
  final bool Function(BookingModel booking)? filter;

  /// Message shown when the (filtered) list is empty.
  final String? emptyMessage;

  const HistoryScreen({super.key, this.title, this.filter, this.emptyMessage});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  static const int _all = -1;

  final TextEditingController _searchCtrl = TextEditingController();
  int _statusFilter = _all; // -1: All, 0: Pending, 1: Confirmed, 2: Cancelled
  String _sortBy = 'newest'; // 'newest', 'oldest', 'departure'
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _statusFilter != _all || _query.isNotEmpty || _sortBy != 'newest';

  void _clearFilters() {
    setState(() {
      _statusFilter = _all;
      _query = '';
      _sortBy = 'newest';
      _searchCtrl.clear();
    });
  }

  List<BookingModel> _applyFilters(List<BookingModel> source) {
    var list = source.where((b) {
      if (_statusFilter != _all && b.status != _statusFilter) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final matches = b.packageName.toLowerCase().contains(q) ||
            'bk${b.id}'.contains(q) ||
            '${b.id}'.contains(q) ||
            (b.vehicleName?.toLowerCase().contains(q) ?? false) ||
            (b.hotelName?.toLowerCase().contains(q) ?? false);
        if (!matches) return false;
      }
      return true;
    }).toList();

    switch (_sortBy) {
      case 'oldest':
        list.sort((a, b) => a.id.compareTo(b.id));
        break;
      case 'departure':
        list.sort((a, b) {
          final da = DateTime.tryParse(a.departureDate);
          final db = DateTime.tryParse(b.departureDate);
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return da.compareTo(db);
        });
        break;
      default:
        list.sort((a, b) => b.id.compareTo(a.id));
    }
    return list;
  }

  Widget _buildStatusChip(
    String label,
    int statusVal,
    int count, {
    Color? color,
  }) {
    final isSelected = _statusFilter == statusVal;
    final activeColor = color ?? AppTheme.primary;
    return ChoiceChip(
      label: Text('$label ($count)'),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _statusFilter = statusVal),
      selectedColor: activeColor.withAlpha(40),
      labelStyle: TextStyle(
        fontSize: 12,
        color: isSelected ? activeColor : context.textMuted,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  PopupMenuItem<String> _sortItem(String value, String label, IconData icon) {
    final selected = _sortBy == value;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: selected ? AppTheme.primary : context.textFaint),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              color: selected ? AppTheme.primary : context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(List<BookingModel> base) {
    int countOf(int status) => base.where((b) => b.status == status).length;

    return Container(
      color: context.surfaceColor,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v.trim()),
                      decoration: InputDecoration(
                        hintText: context.tr('trips.history.search_hint'),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () => setState(() {
                                  _query = '';
                                  _searchCtrl.clear();
                                }),
                              ),
                        isDense: true,
                        filled: true,
                        fillColor: context.subtleFill,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    tooltip: context.tr('trips.history.sort'),
                    icon: Icon(
                      Icons.sort,
                      color: _sortBy == 'newest'
                          ? context.textPrimary
                          : AppTheme.primary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onSelected: (v) => setState(() => _sortBy = v),
                    itemBuilder: (_) => [
                      _sortItem('newest', context.tr('trips.history.sort_newest'), Icons.schedule),
                      _sortItem('oldest', context.tr('trips.history.sort_oldest'), Icons.history),
                      _sortItem(
                        'departure',
                        context.tr('trips.history.sort_departure'),
                        Icons.flight_takeoff,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildStatusChip(context.tr('trips.history.filter_all'), _all, base.length),
                    const SizedBox(width: 8),
                    _buildStatusChip(
                      context.tr('trips.history.filter_pending'),
                      0,
                      countOf(0),
                      color: Colors.amber.shade700,
                    ),
                    const SizedBox(width: 8),
                    _buildStatusChip(
                      context.tr('trips.history.filter_confirmed'),
                      1,
                      countOf(1),
                      color: const Color(0xFF06D6A0),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusChip(
                      context.tr('trips.history.filter_cancelled'),
                      2,
                      countOf(2),
                      color: Colors.red.shade400,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = ref.watch(authNotifierProvider);

    if (!isAuthenticated) {
      return Scaffold(
        appBar: AppBar(
          title: Text(context.tr('trips.history.title')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: context.tintBg(Colors.blue),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_person_outlined, size: 56, color: AppTheme.primary),
                ),
                const SizedBox(height: 20),
                Text(
                  context.tr('trips.history.signin_title'),
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('trips.history.signin_msg'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: context.textMuted, height: 1.5),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    icon: const Icon(Icons.login),
                    label: Text(context.tr('trips.history.login_btn')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bookingsAsync = ref.watch(myBookingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? context.tr('trips.history.title')),
      ),
      body: bookingsAsync.when(
        data: (allBookings) {
          // Base list = bookings allowed by the (optional) screen-level filter.
          final base = widget.filter == null
              ? allBookings
              : allBookings.where(widget.filter!).toList();

          if (base.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                await ref.read(myBookingsProvider.notifier).loadBookings();
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.6,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.airplane_ticket_outlined, size: 64, color: context.textFaint),
                          const SizedBox(height: 16),
                          Text(
                            widget.emptyMessage ?? context.tr('trips.history.empty'),
                            style: TextStyle(fontSize: 16, color: context.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final bookings = _applyFilters(base);

          return Column(
            children: [
              _buildFilterBar(base),
              if (_hasActiveFilters)
                Container(
                  width: double.infinity,
                  color: AppTheme.primary.withAlpha(14),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('trips.history.showing', {'shown': '${bookings.length}', 'total': '${base.length}'}),
                          style: TextStyle(
                            fontSize: 12,
                            color: context.isDark
                                ? AppTheme.primary
                                : AppTheme.primaryDark,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _clearFilters,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(context.tr('common.clear'), style: const TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await ref.read(myBookingsProvider.notifier).loadBookings();
                  },
                  child: bookings.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 64,
                                horizontal: 32,
                              ),
                              child: Column(
                                children: [
                                  Icon(Icons.search_off, size: 56, color: context.textFaint),
                                  const SizedBox(height: 12),
                                  Text(
                                    context.tr('trips.history.no_match'),
                                    style: TextStyle(fontSize: 15, color: context.textMuted),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton(
                                    onPressed: _clearFilters,
                                    child: Text(context.tr('trips.history.clear_filters')),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 800),
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              itemCount: bookings.length,
                              separatorBuilder: (context, sepIndex) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                return _BookingHistoryCard(
                                  booking: bookings[index],
                                );
                              },
                            ),
                          ),
                        ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(context.tr('trips.history.load_error', {'error': '$err'})),
        ),
      ),
    );
  }
}

class _BookingHistoryCard extends ConsumerWidget {
  final BookingModel booking;

  const _BookingHistoryCard({required this.booking});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payLabel = paymentStatusLabel(context, booking);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Booking ID & Status Badge
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    '#BK${booking.id}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: booking.statusColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: booking.statusColor.withAlpha(80)),
                    ),
                    child: Text(
                      bookingStatusLabel(context, booking),
                      style: TextStyle(
                        color: booking.statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            if (booking.isAdvance && payLabel != null) ...[
              Text(
                context.tr('trips.history.advance_line', {'status': payLabel}) +
                    (!booking.isFullyPaid && !booking.isCancelled
                        ? context.tr('trips.history.balance_suffix', {'amount': Formatters.formatCurrency(booking.remainingBalance)})
                        : ''),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: booking.isBalanceOverdue
                      ? context.tintText(Colors.red)
                      : context.tintText(Colors.amber),
                ),
              ),
              const SizedBox(height: 6),
            ],

            // Package Name
            Text(
              booking.packageName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),

            // Travel Dates
            Row(
              children: [
                Icon(Icons.date_range, size: 16, color: context.textFaint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${Formatters.formatDateString(booking.departureDate)} - ${Formatters.formatDateString(booking.arrivalDate)}',
                    style: TextStyle(color: context.textMuted, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.people_outline, size: 16, color: context.textFaint),
                const SizedBox(width: 6),
                Text(
                  context.tr('trips.history.tourists', {'count': '${booking.quantity}'}),
                  style: TextStyle(color: context.textMuted, fontSize: 13),
                ),
                if (booking.paymentMethod != null &&
                    booking.paymentMethod!.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Icon(
                    Icons.payment_outlined,
                    size: 15,
                    color: context.textFaint,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      booking.paymentMethod!,
                      style: TextStyle(color: context.textMuted, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                if (booking.hasPaymentSlip) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: context.tintBg(Colors.green),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.tintBorder(Colors.green)),
                    ),
                    child: Text(
                      context.tr('trips.history.slip_attached'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: context.isDark
                            ? Colors.green.shade200
                            : const Color(0xFF028A66),
                      ),
                    ),
                  ),
                ],
              ],
            ),

            if (booking.hasSelectedSeats || booking.hasHotel) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (booking.hasSelectedSeats)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: context.tintBg(Colors.blue),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: context.tintBorder(Colors.blue)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.event_seat_rounded,
                            size: 13,
                            color: AppTheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            context.tr('trips.history.seats', {'seats': booking.formattedSeats}),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: context.isDark
                                  ? Colors.blue.shade200
                                  : AppTheme.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (booking.hasHotel)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: context.tintBg(Colors.teal),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: context.tintBorder(Colors.teal)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.hotel_outlined,
                            size: 13,
                            color: context.isDark
                                ? Colors.teal.shade200
                                : const Color(0xFF028A66),
                          ),
                          const SizedBox(width: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 200),
                            child: Text(
                              booking.hotelName!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: context.isDark
                                    ? Colors.teal.shade200
                                    : const Color(0xFF026C51),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],

            const Divider(height: 20),

            // Total Amount & Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('trips.history.total_amount'), style: TextStyle(fontSize: 11, color: context.textFaint)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          Formatters.formatCurrency(booking.totalPrice),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    // View Voucher Button
                    OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VoucherScreen(booking: booking),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: const Size(0, 34),
                      ),
                      child: Text(context.tr('trips.history.voucher'), style: const TextStyle(fontSize: 12)),
                    ),

                    // Cancel Button (if pending)
                    if (booking.isPending) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => _confirmCancel(context, ref),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                          minimumSize: const Size(0, 34),
                        ),
                        child: Text(context.tr('trips.history.cancel_btn'), style: const TextStyle(fontSize: 12)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmCancel(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: Text(context.tr('trips.history.cancel_title')),
          content: Text(
            context.tr('trips.history.cancel_confirm', {'id': '${booking.id}', 'package': booking.packageName}),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(context.tr('trips.history.keep')),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogCtx);
                final success = await ref
                    .read(myBookingsProvider.notifier)
                    .cancelBooking(booking.id);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? context.tr('trips.history.cancel_ok')
                            : context.tr('trips.history.cancel_fail'),
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text(context.tr('trips.history.confirm_cancel')),
            ),
          ],
        );
      },
    );
  }
}
