import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../state/admin_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/config/supabase_config.dart';
import 'views/admin_overview_view.dart';
import 'views/admin_bookings_view.dart';
import 'views/admin_packages_view.dart';
import 'views/admin_categories_view.dart';
import 'views/admin_vehicles_view.dart';
import 'views/admin_dates_view.dart';
import 'views/admin_ads_view.dart';
import '../main_nav_screen.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(adminSelectedTabProvider);
    final stats = ref.watch(adminStatsProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    final navItems = [
      _AdminNavItem(title: 'Overview', icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard),
      _AdminNavItem(
        title: 'Bookings',
        icon: Icons.confirmation_number_outlined,
        activeIcon: Icons.confirmation_number,
        badgeCount: stats.pendingBookings,
      ),
      _AdminNavItem(title: 'Tour Packages', icon: Icons.luggage_outlined, activeIcon: Icons.luggage),
      _AdminNavItem(title: 'Destinations & Categories', icon: Icons.category_outlined, activeIcon: Icons.category),
      _AdminNavItem(title: 'Vehicle Rates', icon: Icons.directions_car_outlined, activeIcon: Icons.directions_car),
      _AdminNavItem(title: 'Scheduled Dates', icon: Icons.calendar_month_outlined, activeIcon: Icons.calendar_month),
      _AdminNavItem(title: 'Advertisements', icon: Icons.campaign_outlined, activeIcon: Icons.campaign),
    ];

    final views = const [
      AdminOverviewView(),
      AdminBookingsView(),
      AdminPackagesView(),
      AdminCategoriesView(),
      AdminVehiclesView(),
      AdminDatesView(),
      AdminAdsView(),
    ];

    if (isWide) {
      // Desktop / Web Layout with Permanent Sidebar
      return Scaffold(
        body: Row(
          children: [
            // Left Sidebar
            _buildSidebar(context, ref, navItems, selectedTab),

            // Main Content Area
            Expanded(
              child: Column(
                children: [
                  _buildTopBar(context, ref, navItems[selectedTab].title),
                  Expanded(child: views[selectedTab]),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      // Mobile / Tablet Layout with Drawer
      return Scaffold(
        appBar: AppBar(
          title: Text(navItems[selectedTab].title),
          actions: [
            IconButton(
              tooltip: 'Switch to Tourist Mode',
              icon: const Icon(Icons.travel_explore),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const MainNavScreen()),
                );
              },
            ),
          ],
        ),
        drawer: Drawer(
          child: Column(
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryDark, AppTheme.primary],
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white.withAlpha(40),
                      child: const Icon(Icons.admin_panel_settings, size: 36, color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Admin Console',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Trip Booking Platform',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: navItems.length,
                  itemBuilder: (ctx, i) {
                    final item = navItems[i];
                    final isSelected = selectedTab == i;
                    return ListTile(
                      leading: Icon(isSelected ? item.activeIcon : item.icon, color: isSelected ? AppTheme.primary : Colors.grey.shade700),
                      title: Text(item.title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                      trailing: item.badgeCount != null && item.badgeCount! > 0
                          ? CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.amber.shade700,
                              child: Text('${item.badgeCount}', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                            )
                          : null,
                      selected: isSelected,
                      selectedTileColor: AppTheme.primary.withAlpha(20),
                      onTap: () {
                        ref.read(adminSelectedTabProvider.notifier).state = i;
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.travel_explore, color: AppTheme.primary),
                title: const Text('Back to Tourist View'),
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const MainNavScreen()),
                  );
                },
              ),
            ],
          ),
        ),
        body: views[selectedTab],
      );
    }
  }

  Widget _buildSidebar(BuildContext context, WidgetRef ref, List<_AdminNavItem> navItems, int selectedTab) {
    return Container(
      width: 270,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          // Logo & Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.primaryDark],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.travel_explore, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Trip Admin',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                      Text(
                        'Travel Agency Portal',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Nav Items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              itemCount: navItems.length,
              itemBuilder: (ctx, i) {
                final item = navItems[i];
                final isSelected = selectedTab == i;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: isSelected ? AppTheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => ref.read(adminSelectedTabProvider.notifier).state = i,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              color: isSelected ? Colors.white : Colors.grey.shade700,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.title,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : AppTheme.textPrimary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (item.badgeCount != null && item.badgeCount! > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.white : Colors.amber.shade700,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${item.badgeCount}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? AppTheme.primary : Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 1),

          // Database & Tourist View Footer
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Live DB Indicator
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF06D6A0),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Supabase PostgreSQL Online',
                        style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Switch to Tourist View Button
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const MainNavScreen()),
                      );
                    },
                    icon: const Icon(Icons.phone_android, size: 16),
                    label: const Text('Open Tourist View', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, WidgetRef ref, String title) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
          ),
          Row(
            children: [
              // Supabase Cloud Chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  border: Border.all(color: Colors.green.shade200),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_done, size: 14, color: Colors.green),
                    const SizedBox(width: 6),
                    Text(
                      SupabaseConfig.isConfigured ? 'Live Cloud' : 'Demo Mode',
                      style: const TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Admin Avatar
              const CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primary,
                child: Icon(Icons.person, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 8),
              const Text(
                'Admin',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminNavItem {
  final String title;
  final IconData icon;
  final IconData activeIcon;
  final int? badgeCount;

  _AdminNavItem({
    required this.title,
    required this.icon,
    required this.activeIcon,
    this.badgeCount,
  });
}
