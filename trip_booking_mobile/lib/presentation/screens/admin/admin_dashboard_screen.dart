import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trip_booking_mobile/presentation/screens/admin/views/admin_dates_view.dart';
import '../../../state/admin_providers.dart';
import '../../../state/providers.dart';
import '../../../state/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import 'views/admin_overview_view.dart';
import 'views/admin_bookings_view.dart';
import 'views/admin_packages_view.dart';
import 'views/admin_popular_packages_view.dart';
import 'views/admin_categories_view.dart';
import 'views/admin_vehicles_view.dart';
import 'views/admin_hotels_view.dart';
import 'views/admin_ads_view.dart';
import 'views/admin_home_screen_view.dart';
import 'admin_login_screen.dart';
import '../main_nav_screen.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(adminSelectedTabProvider);
    final stats = ref.watch(adminStatsProvider);
    final popularCount = ref.watch(adminPopularCountProvider);

    final navItems = [
      _AdminNavItem(
        title: 'Overview',
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard,
      ),
      _AdminNavItem(
        title: 'Bookings',
        icon: Icons.confirmation_number_outlined,
        activeIcon: Icons.confirmation_number,
        badgeCount: stats.pendingBookings,
      ),
      _AdminNavItem(
        title: 'Tour Packages',
        icon: Icons.luggage_outlined,
        activeIcon: Icons.luggage,
      ),
      _AdminNavItem(
        title: 'Popular Tours',
        icon: Icons.star_border,
        activeIcon: Icons.star,
        badgeCount: popularCount,
      ),
      _AdminNavItem(
        title: 'Destinations & Categories',
        icon: Icons.category_outlined,
        activeIcon: Icons.category,
      ),
      _AdminNavItem(
        title: 'Vehicles & Fleet',
        icon: Icons.directions_bus_outlined,
        activeIcon: Icons.directions_bus,
      ),
      _AdminNavItem(
        title: 'Hotels',
        icon: Icons.hotel_outlined,
        activeIcon: Icons.hotel,
      ),
      _AdminNavItem(
        title: 'Dates & Seat Maps',
        icon: Icons.calendar_month_outlined,
        activeIcon: Icons.calendar_month,
      ),
      _AdminNavItem(
        title: 'Advertisements',
        icon: Icons.campaign_outlined,
        activeIcon: Icons.campaign,
      ),
      _AdminNavItem(
        title: 'Manage Home Screen',
        icon: Icons.home_outlined,
        activeIcon: Icons.home,
      ),
    ];

    final views = const [
      AdminOverviewView(),
      AdminBookingsView(),
      AdminPackagesView(),
      AdminPopularPackagesView(),
      AdminCategoriesView(),
      AdminVehiclesView(),
      AdminHotelsView(),
      AdminDatesView(),
      AdminAdsView(),
      AdminHomeScreenView(),
    ];


    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 1000;
    final profile = ref.watch(authRepositoryProvider).getUserProfile();
    final adminName = profile['name']?.isNotEmpty == true
        ? profile['name']
        : 'Admin';
    final adminEmail = profile['email']?.isNotEmpty == true
        ? profile['email']
        : 'admin@tripbooking.com';

    if (isDesktop) {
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
      // Mobile / Tablet Layout with Adaptive Drawer & Touch AppBar
      return Scaffold(
        appBar: AppBar(
          title: Text(
            navItems[selectedTab].title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          actions: [
            // Cloud Firestore Status Indicator
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                border: Border.all(color: Colors.green.shade200),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF06D6A0),
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (screenWidth > 380) ...[
                    const SizedBox(width: 6),
                    Text(
                      Firebase.apps.isNotEmpty ? 'Live DB' : 'Demo',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Quick Logout
            IconButton(
              tooltip: 'Sign Out',
              icon: const Icon(Icons.logout, size: 20, color: Colors.red),
              onPressed: () => _confirmSignOut(context, ref),
            ),
            const SizedBox(width: 4),
          ],
        ),
        drawer: Drawer(
          child: Column(
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryDark, AppTheme.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white.withAlpha(40),
                      child: const Icon(
                        Icons.admin_panel_settings,
                        size: 32,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            adminName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            adminEmail,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(30),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Administrator',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: navItems.length,
                  itemBuilder: (ctx, i) {
                    final item = navItems[i];
                    final isSelected = selectedTab == i;
                    return ListTile(
                      leading: Icon(
                        isSelected ? item.activeIcon : item.icon,
                        color: isSelected
                            ? AppTheme.primary
                            : Colors.black,
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.textPrimary,
                        ),
                      ),
                      trailing: item.badgeCount != null && item.badgeCount! > 0
                          ? CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.amber.shade700,
                              child: Text(
                                '${item.badgeCount}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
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

              // Drawer Footer with Status & Sign Out
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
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
                            'Cloud Firestore Online',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (!kIsWeb) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const MainNavScreen()),
                            );
                          },
                          icon: const Icon(Icons.explore_outlined, size: 16, color: AppTheme.primary),
                          label: const Text(
                            'View Tourist App',
                            style: TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.primary),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _confirmSignOut(context, ref);
                        },
                        icon: const Icon(
                          Icons.logout,
                          size: 16,
                          color: Colors.red,
                        ),
                        label: const Text(
                          'Sign Out',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.red.shade50,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: views[selectedTab],
      );
    }
  }

  Widget _buildSidebar(
    BuildContext context,
    WidgetRef ref,
    List<_AdminNavItem> navItems,
    int selectedTab,
  ) {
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
                  child: const Icon(
                    Icons.travel_explore,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Trip Admin',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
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
                      onTap: () =>
                          ref.read(adminSelectedTabProvider.notifier).state = i,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.black,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.title,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : AppTheme.textPrimary,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (item.badgeCount != null && item.badgeCount! > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.amber.shade700,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${item.badgeCount}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? AppTheme.primary
                                        : Colors.white,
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

          // Database & Sign Out Footer
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (!kIsWeb) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 38,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const MainNavScreen()),
                        );
                      },
                      icon: const Icon(Icons.explore_outlined, size: 16, color: AppTheme.primary),
                      label: const Text(
                        'View Tourist App',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // Sign Out Button
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: TextButton.icon(
                    onPressed: () => _confirmSignOut(context, ref),
                    icon: const Icon(Icons.logout, size: 16, color: Colors.red),
                    label: const Text(
                      'Sign Out',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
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
    final profile = ref.watch(authRepositoryProvider).getUserProfile();
    final adminName = profile['name']?.isNotEmpty == true
        ? profile['name']
        : 'Admin';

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
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          Row(
            children: [
              // Switch to Tourist App Button (non-web only)
              if (!kIsWeb) ...[
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MainNavScreen()),
                    );
                  },
                  icon: const Icon(Icons.travel_explore, size: 16),
                  label: const Text('View Tourist App', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: const Size(0, 36),
                  ),
                ),
                const SizedBox(width: 12),
              ],

              // Admin Avatar & Name
              const CircleAvatar(
                radius: 17,
                backgroundColor: AppTheme.primary,
                child: Icon(Icons.person, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
              Text(
                adminName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 12),

              // Sign Out Icon Button
              IconButton(
                tooltip: 'Sign Out of Admin Portal',
                icon: const Icon(Icons.logout, size: 20, color: Colors.red),
                onPressed: () => _confirmSignOut(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'Are you sure you want to sign out of the Admin Portal?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(authNotifierProvider.notifier).signOut();
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
          builder: (_) => const AdminModeScope(child: AdminLoginScreen()),
        ),
          (route) => false,
        );
      }
    }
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
