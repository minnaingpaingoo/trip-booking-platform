import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trip_booking_mobile/data/models/advertisement_model.dart';
import 'package:trip_booking_mobile/data/repositories/package_repository.dart';
import 'package:trip_booking_mobile/data/services/cloudinary_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../state/providers.dart';

class AdminAdsView extends ConsumerStatefulWidget {
  const AdminAdsView({super.key});

  @override
  ConsumerState<AdminAdsView> createState() => _AdminAdsViewState();
}

class _AdminAdsViewState extends ConsumerState<AdminAdsView> {
  final ImagePicker _picker = ImagePicker();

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
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    'Manage sponsor promotional banners and optional vendor links shown on tourist screens',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showAdDialog(context, repo),
                icon: const Icon(Icons.add_photo_alternate, size: 18),
                label: const Text('Add Sponsor Banner'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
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
                  return const Center(
                    child: Text('No advertisements created yet.'),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth > 800
                        ? 3
                        : (constraints.maxWidth > 500 ? 2 : 1);

                    return GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 245,
                      ),
                      itemCount: ads.length,
                      itemBuilder: (ctx, i) {
                        final ad = ads[i];
                        return Card(
                          elevation: 1.5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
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
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  const Center(
                                            child: Icon(
                                              Icons.campaign,
                                              size: 40,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        )
                                      : const Center(
                                          child: Icon(
                                            Icons.campaign,
                                            size: 40,
                                            color: Colors.grey,
                                          ),
                                        ),
                                ),
                              ),
                              // Details, Vendor Link, Edit & Delete
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  10,
                                  6,
                                  10,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            ad.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            ad.companyName,
                                            style: TextStyle(
                                              color: Colors.grey.shade600,
                                              fontSize: 11,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (ad.hasLink) ...[
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.link,
                                                  size: 13,
                                                  color: AppTheme.primary,
                                                ),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    ad.resolvedLinkUri!
                                                        .toString(),
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      color: AppTheme.primary,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit Banner',
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                        color: AppTheme.primary,
                                      ),
                                      onPressed: () => _showAdDialog(
                                        context,
                                        repo,
                                        existing: ad,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete Banner',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: Colors.red,
                                      ),
                                      onPressed: () =>
                                          _confirmDeleteAd(context, repo, ad),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAdDialog(
    BuildContext context,
    PackageRepository repo, {
    AdvertisementModel? existing,
  }) {
    final isEditing = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final companyCtrl = TextEditingController(
      text: existing?.companyName ?? '',
    );
    final picCtrl = TextEditingController(text: existing?.picture ?? '');
    final linkCtrl = TextEditingController(text: existing?.linkUrl ?? '');

    Uint8List? pickedBytes;
    String? pickedFileName;
    bool isSaving = false;
    String? errorText;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final existingPreviewUrl =
              picCtrl.text.trim().isNotEmpty
                  ? CloudinaryStorageService.resolveImageUrl(
                      picCtrl.text.trim(),
                      folder: CloudinaryStorageService.advertisementsFolder,
                    )
                  : null;

          return AlertDialog(
            title: Text(isEditing ? 'Edit Sponsor Banner' : 'Add Sponsor Banner'),
            content: SizedBox(
              width: MediaQuery.of(context).size.width < 480
                  ? double.maxFinite
                  : 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image Preview + Pick Image Button
                    Container(
                      height: 140,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: pickedBytes != null
                          ? Image.memory(pickedBytes!, fit: BoxFit.cover)
                          : (existingPreviewUrl != null
                              ? Image.network(
                                  existingPreviewUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (ctx, err, st) => const Center(
                                    child: Icon(
                                      Icons.campaign_outlined,
                                      size: 40,
                                      color: Colors.grey,
                                    ),
                                  ),
                                )
                              : const Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        size: 36,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'Banner Image Preview',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final file = await _picker.pickImage(
                                    source: ImageSource.gallery,
                                    imageQuality: 85,
                                    maxWidth: 1400,
                                  );
                                  if (file == null) return;
                                  final bytes = await file.readAsBytes();
                                  setDialogState(() {
                                    pickedBytes = bytes;
                                    pickedFileName = file.name;
                                    errorText = null;
                                  });
                                },
                          icon: const Icon(Icons.upload_file, size: 16),
                          label: Text(
                            pickedBytes != null
                                ? 'Change Image'
                                : 'Upload to Cloudinary',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        if (pickedFileName != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              pickedFileName!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.green,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Banner Title *',
                        hintText: 'e.g. Royal-D Energy Drink',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: companyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Company / Vendor Name *',
                        hintText: 'e.g. Royal-D Ltd.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: linkCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Vendor Website / Link URL (Optional)',
                        hintText: 'e.g. https://www.vendor-site.com',
                        prefixIcon: Icon(Icons.link, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: picCtrl,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Image URL (or upload above)',
                        hintText: 'https://res.cloudinary.com/...',
                      ),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorText!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        final title = titleCtrl.text.trim();
                        final company = companyCtrl.text.trim();
                        final rawLink = linkCtrl.text.trim();
                        var picture = picCtrl.text.trim();

                        if (title.isEmpty || company.isEmpty) {
                          setDialogState(
                            () => errorText =
                                'Please enter both Banner Title and Company Name.',
                          );
                          return;
                        }
                        if (pickedBytes == null && picture.isEmpty) {
                          setDialogState(
                            () => errorText =
                                'Please upload a banner image or provide an image URL.',
                          );
                          return;
                        }

                        String? normalizedLink;
                        if (rawLink.isNotEmpty) {
                          final parsed =
                              AdvertisementModel.normalizeLinkUri(rawLink);
                          if (parsed == null) {
                            setDialogState(
                              () => errorText =
                                  'Please enter a valid http/https vendor URL (e.g. https://example.com).',
                            );
                            return;
                          }
                          normalizedLink = parsed.toString();
                        }

                        setDialogState(() {
                          isSaving = true;
                          errorText = null;
                        });

                        try {
                          if (pickedBytes != null) {
                            picture = await repo.uploadImage(
                              bytes: pickedBytes!,
                              originalName: pickedFileName ?? 'ad_banner.jpg',
                              bucket:
                                  CloudinaryStorageService.advertisementsFolder,
                              prefix: 'ad',
                            );
                          }

                          if (isEditing) {
                            final updated = existing.copyWith(
                              title: title,
                              companyName: company,
                              picture: picture,
                              linkUrl: normalizedLink,
                              clearLinkUrl: normalizedLink == null,
                            );
                            await repo.updateAdvertisement(updated);
                          } else {
                            await repo.createAdvertisement(
                              title,
                              company,
                              picture,
                              linkUrl: normalizedLink,
                            );
                          }

                          ref.invalidate(advertisementsProvider);

                          if (dialogCtx.mounted) {
                            Navigator.pop(dialogCtx);
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEditing
                                      ? 'Sponsor banner updated!'
                                      : 'Sponsor banner added!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() {
                            isSaving = false;
                            errorText = 'Save failed: $e';
                          });
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isEditing ? 'Save Changes' : 'Add Banner'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteAd(
    BuildContext context,
    PackageRepository repo,
    AdvertisementModel ad,
  ) {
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
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await repo.deleteAdvertisement(ad.id);
              if (ad.picture.isNotEmpty) {
                await repo.deleteImage(
                  imageUrlOrPath: ad.picture,
                  bucket: CloudinaryStorageService.advertisementsFolder,
                );
              }
              ref.invalidate(advertisementsProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Banner deleted.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
