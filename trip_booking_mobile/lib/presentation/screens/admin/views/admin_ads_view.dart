import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trip_booking_mobile/data/models/advertisement_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../state/providers.dart';

class AdminAdsView extends ConsumerStatefulWidget {
  const AdminAdsView({super.key});

  @override
  ConsumerState<AdminAdsView> createState() => _AdminAdsViewState();
}

class _AdminAdsViewState extends ConsumerState<AdminAdsView> {
  @override
  Widget build(BuildContext context) {
    final adsAsync = ref.watch(advertisementsProvider);
    final repo = ref.watch(packageRepositoryProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    return Padding(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                    'Advertisements & Sponsors',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                  ),
                  Text(
                    'Manage sponsor promotional banners displayed on tourist mobile screens',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddAdDialog(context, repo),
                icon: const Icon(Icons.add_photo_alternate, size: 18),
                label: const Text('Add Sponsor Banner'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Ads Grid
          Expanded(
            child: adsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (ads) {
                if (ads.isEmpty) {
                  return const Center(child: Text('No advertisements created yet.'));
                }

                return LayoutBuilder(builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth > 800 ? 3 : (constraints.maxWidth > 500 ? 2 : 1);

                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 220,
                    ),
                    itemCount: ads.length,
                    itemBuilder: (ctx, i) {
                      final ad = ads[i];
                      return Card(
                        elevation: 1.5,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Picture
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                color: Colors.grey.shade100,
                                child: ad.pictureUrl != null
                                    ? Image.network(
                                        ad.pictureUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => const Center(
                                          child: Icon(Icons.campaign, size: 40, color: Colors.grey),
                                        ),
                                      )
                                    : const Center(
                                        child: Icon(Icons.campaign, size: 40, color: Colors.grey),
                                      ),
                              ),
                            ),
                            // Details & Delete
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ad.title,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          ad.companyName,
                                          style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete Banner',
                                    icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                                    onPressed: () => _confirmDeleteAd(context, repo, ref, ad),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddAdDialog(BuildContext context, dynamic repo) {
    final titleCtrl = TextEditingController();
    final companyCtrl = TextEditingController();
    final picCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Add Sponsor Banner'),
        content: SizedBox(
          width: MediaQuery.of(context).size.width < 450 ? double.maxFinite : 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Banner Title *', hintText: 'e.g. Royal-D Energy Drink'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: companyCtrl,
                decoration: const InputDecoration(labelText: 'Company / Brand *', hintText: 'e.g. Royal-D Ltd.'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: picCtrl,
                decoration: const InputDecoration(labelText: 'Picture File / URL *', hintText: 'e.g. Royal D upd.png or https://...'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final t = titleCtrl.text.trim();
              final c = companyCtrl.text.trim();
              final p = picCtrl.text.trim();

              if (t.isEmpty || c.isEmpty || p.isEmpty) return;
              Navigator.pop(dialogCtx);

              await repo.createAdvertisement(t, c, p);
              ref.invalidate(advertisementsProvider);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Advertisement added!')),
                );
              }
            },
            child: const Text('Add Banner'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAd(BuildContext context, dynamic repo, WidgetRef ref, AdvertisementModel ad) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Banner?'),
          ],
        ),
        content: Text(
          'Are you sure you want to delete the advertisement banner for "${ad.companyName}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await repo.deleteAdvertisement(ad.id);
              if (ad.picture.isNotEmpty) {
                await repo.deleteImage(
                  imageUrlOrPath: ad.picture,
                  bucket: 'advertisements',
                );
              }
              ref.invalidate(advertisementsProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Banner deleted.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
