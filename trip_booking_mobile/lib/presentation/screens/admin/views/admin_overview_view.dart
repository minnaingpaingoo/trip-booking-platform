import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../state/admin_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/booking_model.dart';

class AdminOverviewView extends ConsumerWidget {
  const AdminOverviewView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);
    final bookingsAsync = ref.watch(adminBookingsProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting & Quick Action Banner
          _buildHeaderBanner(context, ref, stats),
          const SizedBox(height: 24),

          // KPI Cards Grid
          _buildKpiGrid(context, stats, isWide),
          const SizedBox(height: 28),

          // Booking Status Distribution Card
          _buildStatusBreakdown(context, stats),
          const SizedBox(height: 28),

          // Recent Pending Bookings Queue
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Booking Requests',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              TextButton.icon(
                onPressed: () {
                  ref.read(adminSelectedTabProvider.notifier).state = 1; // Go to Bookings Tab
                },
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('View All Bookings'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          bookingsAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
            error: (err, _) => Center(child: Text('Error loading bookings: $err')),
            data: (bookings) {
              if (bookings.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          const Text('No bookings found in database.', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final recent = bookings.take(6).toList();
              return Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recent.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (ctx, index) {
                    final b = recent[index];
                    return _buildBookingRow(context, ref, b);
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBanner(BuildContext context, WidgetRef ref, AdminStats stats) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withAlpha(50),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 14,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(40),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.shield_outlined, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Trip Admin Console',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Live Cloud Firestore & Firebase Storage connected',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          if (stats.pendingBookings > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.shade400,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.notifications_active, color: Colors.black87, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    '${stats.pendingBookings} Pending Requests',
                    style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, AdminStats stats, bool isWide) {
    final cards = [
      _KpiCardData(
        title: 'Total Revenue',
        value: Formatters.formatCurrency(stats.totalRevenue),
        icon: Icons.payments_outlined,
        color: const Color(0xFF06D6A0),
        subtitle: 'Confirmed bookings revenue',
      ),
      _KpiCardData(
        title: 'Total Bookings',
        value: '${stats.totalBookings}',
        icon: Icons.confirmation_number_outlined,
        color: AppTheme.primary,
        subtitle: '${stats.pendingBookings} pending approval',
      ),
      _KpiCardData(
        title: 'Tour Packages',
        value: '${stats.totalPackages}',
        icon: Icons.luggage_outlined,
        color: const Color(0xFFFFB703),
        subtitle: 'Across ${stats.totalCategories} tour categories',
      ),
      _KpiCardData(
        title: 'Destinations',
        value: '${stats.totalSubcategories}',
        icon: Icons.location_on_outlined,
        color: const Color(0xFF9C27B0),
        subtitle: 'State & regional itineraries',
      ),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final crossAxisCount = width > 1100 ? 4 : (width > 600 ? 2 : 1);
      final extent = width > 600 ? 116.0 : 98.0;

      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          mainAxisExtent: extent,
        ),
        itemCount: cards.length,
        itemBuilder: (context, index) {
          final c = cards[index];
          return Card(
            elevation: 1.5,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: c.color.withAlpha(30),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(c.icon, color: c.color, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          c.title,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                        ),
                        Text(
                          c.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildStatusBreakdown(BuildContext context, AdminStats stats) {
    final total = stats.totalBookings > 0 ? stats.totalBookings : 1;
    final confirmedPct = (stats.confirmedBookings / total * 100).round();
    final pendingPct = (stats.pendingBookings / total * 100).round();
    final cancelledPct = (stats.cancelledBookings / total * 100).round();

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Bookings Status Breakdown',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  'Total: ${stats.totalBookings} orders',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: [
                    if (stats.confirmedBookings > 0)
                      Expanded(
                        flex: stats.confirmedBookings,
                        child: Container(color: const Color(0xFF06D6A0)),
                      ),
                    if (stats.pendingBookings > 0)
                      Expanded(
                        flex: stats.pendingBookings,
                        child: Container(color: Colors.amber.shade600),
                      ),
                    if (stats.cancelledBookings > 0)
                      Expanded(
                        flex: stats.cancelledBookings,
                        child: Container(color: Colors.red.shade400),
                      ),
                    if (stats.totalBookings == 0)
                      Expanded(
                        child: Container(color: Colors.grey.shade300),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Legend
            Wrap(
              spacing: 24,
              runSpacing: 12,
              alignment: WrapAlignment.spaceAround,
              children: [
                _buildLegendItem('Confirmed', stats.confirmedBookings, '$confirmedPct%', const Color(0xFF06D6A0)),
                _buildLegendItem('Pending', stats.pendingBookings, '$pendingPct%', Colors.amber.shade600),
                _buildLegendItem('Cancelled', stats.cancelledBookings, '$cancelledPct%', Colors.red.shade400),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, int count, String pct, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            Text('$count ($pct)', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          ],
        ),
      ],
    );
  }

  Widget _buildBookingRow(BuildContext context, WidgetRef ref, BookingModel b) {
    Color badgeColor;
    String badgeText;
    switch (b.status) {
      case 1:
        badgeColor = const Color(0xFF06D6A0);
        badgeText = 'Confirmed';
        break;
      case 2:
        badgeColor = Colors.red.shade400;
        badgeText = 'Cancelled';
        break;
      default:
        badgeColor = Colors.amber.shade700;
        badgeText = 'Pending';
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        backgroundColor: AppTheme.primary.withAlpha(25),
        child: Text(
          b.name.isNotEmpty ? b.name[0].toUpperCase() : 'T',
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              b.packageName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              badgeText,
              style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            'Tourist: ${b.name} (${b.phone}) • ${b.quantity} People',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          Text(
            'Departure: ${b.departureDate} • Total: ${Formatters.formatCurrency(b.totalPrice)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primary),
          ),
        ],
      ),
      trailing: b.status == 0
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Confirm Booking',
                  icon: const Icon(Icons.check_circle, color: Color(0xFF06D6A0)),
                  onPressed: () async {
                    await ref.read(adminBookingsProvider.notifier).confirmBooking(b.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Booking #${b.id} confirmed!')),
                      );
                    }
                  },
                ),
                IconButton(
                  tooltip: 'Cancel Booking',
                  icon: const Icon(Icons.cancel, color: Colors.red),
                  onPressed: () async {
                    await ref.read(adminBookingsProvider.notifier).cancelBooking(b.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Booking #${b.id} cancelled.')),
                      );
                    }
                  },
                ),
              ],
            )
          : null,
    );
  }
}

class _KpiCardData {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;

  _KpiCardData({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.subtitle,
  });
}
