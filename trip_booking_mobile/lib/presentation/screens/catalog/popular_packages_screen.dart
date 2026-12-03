import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../data/models/package_model.dart';
import '../../../state/providers.dart';
import '../../widgets/package_card.dart';
import 'package_detail_screen.dart';

/// Customer-side screen listing ALL popular tour packages
/// (opened from "See More" on the Home Screen).
class PopularPackagesScreen extends ConsumerWidget {
  const PopularPackagesScreen({super.key});

  void _openDetail(BuildContext context, PackageModel pkg) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PackageDetailScreen(package: pkg)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final popularAsync = ref.watch(featuredPackagesProvider);
    final isWide = MediaQuery.of(context).size.width > 500;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: context.surfaceColor,
        foregroundColor: context.textPrimary,
        centerTitle: false,
        title: Text(
          context.tr('home.popular_title'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: popularAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.orange),
                const SizedBox(height: 12),
                Text(context.tr('home.popular.failed', {'error': '$err'}), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(featuredPackagesProvider),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(context.tr('common.retry')),
                ),
              ],
            ),
          ),
        ),
        data: (packages) {
          if (packages.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_outline_rounded, size: 48, color: context.textFaint),
                  const SizedBox(height: 12),
                  Text(
                    context.tr('home.no_popular'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: context.textMuted,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(featuredPackagesProvider),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: isWide
                    ? GridView.builder(
                        padding: const EdgeInsets.all(20),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 420,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 18,
                          mainAxisExtent: 340,
                        ),
                        itemCount: packages.length,
                        itemBuilder: (context, index) {
                          final pkg = packages[index];
                          return PackageCard(
                            package: pkg,
                            margin: EdgeInsets.zero,
                            onTap: () => _openDetail(context, pkg),
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: packages.length,
                        itemBuilder: (context, index) {
                          final pkg = packages[index];
                          return PackageCard(
                            package: pkg,
                            onTap: () => _openDetail(context, pkg),
                          );
                        },
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
