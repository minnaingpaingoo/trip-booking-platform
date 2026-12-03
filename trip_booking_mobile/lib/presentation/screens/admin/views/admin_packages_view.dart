import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../utils/app_image_picker.dart';
import '../../../../state/admin_providers.dart';
import '../../../../state/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/package_model.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/subcategory_model.dart';
import '../../../../data/models/hotel_model.dart';
import '../../../../data/models/vehicle_model.dart';
import '../../catalog/package_detail_screen.dart';

class AdminPackagesView extends ConsumerStatefulWidget {
  const AdminPackagesView({super.key});

  @override
  ConsumerState<AdminPackagesView> createState() => _AdminPackagesViewState();
}

class _AdminPackagesViewState extends ConsumerState<AdminPackagesView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final packagesAsync = ref.watch(adminPackagesProvider);
    final categoriesAsync = ref.watch(adminCategoriesProvider);
    final subcategoriesAsync = ref.watch(adminSubcategoriesProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    final categories = categoriesAsync.asData?.value ?? [];
    final subcategories = subcategoriesAsync.asData?.value ?? [];

    return Padding(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Add Package button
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
                    'Tour Packages Management',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                  ),
                  Text(
                    'Create, update, or remove tour itineraries and pricing',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showPackageDialog(null, categories, subcategories),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Tour Package'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Search Box
          SizedBox(
            width: isWide ? 380 : double.infinity,
            height: 44,
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search packages by title or destination...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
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
          const SizedBox(height: 16),

          // Packages Grid / List
          Expanded(
            child: packagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (packages) {
                final query = _searchController.text.trim().toLowerCase();
                final filtered = query.isEmpty
                    ? packages
                    : packages.where((p) {
                        return p.name.toLowerCase().contains(query) ||
                            (p.categoryName?.toLowerCase().contains(query) ?? false) ||
                            p.detail.toLowerCase().contains(query);
                      }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        const Text('No packages found.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                      ],
                    ),
                  );
                }

                return LayoutBuilder(builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final crossAxisCount = width > 1200 ? 3 : (width > 700 ? 2 : 1);

                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 220,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final p = filtered[i];
                      return _buildPackageCard(p, categories, subcategories);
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

  Widget _buildPackageCard(PackageModel p, List<CategoryModel> categories, List<SubcategoryModel> subcategories) {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Category Chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.categoryName ?? p.resolvedCategoryName ?? 'Category #${p.categoryId}',
                    style: const TextStyle(color: AppTheme.primaryDark, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                const Spacer(),
                if (p.isPopular) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.amber.shade300, width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, size: 11, color: Colors.amber.shade800),
                        const SizedBox(width: 3),
                        Text(
                          'Popular',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                // Photos count badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.photo_library_outlined, size: 12, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text('${p.allPictures.length} photo${p.allPictures.length == 1 ? "" : "s"}', style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Duration
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text('${p.noOfDays} Days', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Title
            Text(
              p.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),

            // Detail
            Expanded(
              child: Text(
                p.detail,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.3),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            const Divider(height: 16),

            // Bottom: Price & Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Price per Tourist', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text(
                      Formatters.formatCurrency(p.price),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.primary),
                    ),
                  ],
                ),
                Row(
                  children: [
                    // Popular Star Toggle
                    IconButton(
                      tooltip: p.isPopular ? 'Featured on Home (Click to remove)' : 'Feature on Home Screen (Popular)',
                      icon: Icon(
                        p.isPopular ? Icons.star : Icons.star_border,
                        size: 20,
                        color: p.isPopular ? Colors.amber.shade700 : Colors.grey,
                      ),
                      onPressed: () async {
                        final nextVal = !p.isPopular;
                        final ok = await ref.read(adminPackagesProvider.notifier).togglePopular(p.id, nextVal);
                        if (mounted && ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(nextVal
                                  ? '⭐ "${p.name}" featured on Tourist Home Screen!'
                                  : '"${p.name}" removed from Home Screen.'),
                              backgroundColor: nextVal ? const Color(0xFF06D6A0) : const Color(0xFF1D2A44),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    ),
                    // Preview
                    IconButton(
                      tooltip: 'Preview Package',
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PackageDetailScreen(package: p)),
                        );
                      },
                    ),
                    // Edit
                    IconButton(
                      tooltip: 'Edit Package',
                      icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
                      onPressed: () => _showPackageDialog(p, categories, subcategories),
                    ),
                    // Delete
                    IconButton(
                      tooltip: 'Delete Package',
                      icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      onPressed: () => _confirmDeletePackage(p),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotTab({
    required int slot,
    required String label,
    required String subtitle,
    required bool isSelected,
    required Uint8List? bytes,
    required String? existingUrl,
    required VoidCallback onTap,
  }) {
    final hasImage = bytes != null || (existingUrl != null && existingUrl.isNotEmpty);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primary.withAlpha(20) : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppTheme.primary : (hasImage ? Colors.green.shade400 : Colors.grey.shade300),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      width: 44,
                      height: 44,
                      color: Colors.grey.shade200,
                      child: bytes != null
                          ? Image.memory(bytes, fit: BoxFit.cover)
                          : (existingUrl != null && existingUrl.isNotEmpty
                              ? Image.network(
                                  existingUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(Icons.broken_image, size: 18, color: Colors.grey),
                                )
                              : Icon(
                                  slot == 1 ? Icons.star_border : Icons.add_photo_alternate_outlined,
                                  size: 20,
                                  color: Colors.grey.shade400,
                                )),
                    ),
                  ),
                  if (hasImage)
                    Positioned(
                      top: -3,
                      right: -3,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                        child: const Icon(Icons.check, size: 9, color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: slot == 1 ? Colors.amber.shade800 : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPackageDialog(
    PackageModel? existing,
    List<CategoryModel> categories,
    List<SubcategoryModel> subcategories,
  ) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.price.toString() : '');
    final daysCtrl = TextEditingController(text: existing != null ? existing.noOfDays.toString() : '3');
    final advanceCtrl = TextEditingController(
      text: existing?.advanceAmount?.toString() ?? '',
    );
    final detailCtrl = TextEditingController(text: existing?.detail ?? '');

    // 3 Image controllers
    final pic1Ctrl = TextEditingController(text: existing?.picture1 ?? '');
    final pic2Ctrl = TextEditingController(text: existing?.picture2 ?? '');
    final pic3Ctrl = TextEditingController(text: existing?.picture3 ?? '');

    final sortedCategories = List<CategoryModel>.from(categories)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final sortedSubcategories = List<SubcategoryModel>.from(subcategories)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    int selectedCatId = existing?.categoryId ?? (sortedCategories.isNotEmpty ? sortedCategories.first.id : 1);
    int selectedSubId = existing?.subcategoryId ?? (sortedSubcategories.isNotEmpty ? sortedSubcategories.first.id : 11);

    // 3 Image Slot States
    Uint8List? selectedImageBytes1;
    String? selectedImageName1;
    bool removeImage1 = false;

    Uint8List? selectedImageBytes2;
    String? selectedImageName2;
    bool removeImage2 = false;

    Uint8List? selectedImageBytes3;
    String? selectedImageName3;
    bool removeImage3 = false;

    int activeSlot = 1;
    bool isUploading = false;
    bool showManualUrl = false;
    bool isPopular = existing?.isPopular ?? false;

    final allHotels = ref.read(adminHotelsProvider).asData?.value ?? <HotelModel>[];
    final allVehicles =
        ref.read(adminVehiclesProvider).asData?.value ?? <VehicleModel>[];
    final expressVehicles = allVehicles
        .where((v) => v.isActive && v.supportsSeatSelection)
        .toList();
    final selectedHotelIds = Set<int>.from(existing?.hotelIds ?? const <int>[]);
    int? defaultHotelId = existing?.defaultHotelId;
    int? defaultVehicleId = existing?.defaultVehicleId;

    showDialog(
      context: context,
      barrierDismissible: !isUploading,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final filteredSubs = sortedSubcategories.where((s) => s.categoryId == selectedCatId).toList();
          if (filteredSubs.isNotEmpty && !filteredSubs.any((s) => s.id == selectedSubId)) {
            selectedSubId = filteredSubs.first.id;
          }

          final screenWidth = MediaQuery.of(context).size.width;
          final isCompact = screenWidth < 550;

          Uint8List? getSlotBytes(int slot) {
            if (slot == 1) return selectedImageBytes1;
            if (slot == 2) return selectedImageBytes2;
            return selectedImageBytes3;
          }

          String? getSlotName(int slot) {
            if (slot == 1) return selectedImageName1;
            if (slot == 2) return selectedImageName2;
            return selectedImageName3;
          }

          String? getSlotExistingUrl(int slot) {
            if (slot == 1) return removeImage1 ? null : existing?.pictureUrl;
            if (slot == 2) return removeImage2 ? null : existing?.picture2Url;
            return removeImage3 ? null : existing?.picture3Url;
          }


          Future<void> pickImageForSlot(int slot) async {
            try {
              final result = await pickImageFromDevice();
              if (result != null) {
                setDialogState(() {
                  if (slot == 1) {
                    selectedImageBytes1 = result.bytes;
                    selectedImageName1 = result.name;
                    removeImage1 = false;
                  } else if (slot == 2) {
                    selectedImageBytes2 = result.bytes;
                    selectedImageName2 = result.name;
                    removeImage2 = false;
                  } else if (slot == 3) {
                    selectedImageBytes3 = result.bytes;
                    selectedImageName3 = result.name;
                    removeImage3 = false;
                  }
                });
              }
            } catch (err) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to pick image: $err'), backgroundColor: Colors.red),
                );
              }
            }
          }

          void clearSlot(int slot) {
            setDialogState(() {
              if (slot == 1) {
                selectedImageBytes1 = null;
                selectedImageName1 = null;
                pic1Ctrl.clear();
                removeImage1 = true;
              } else if (slot == 2) {
                selectedImageBytes2 = null;
                selectedImageName2 = null;
                pic2Ctrl.clear();
                removeImage2 = true;
              } else if (slot == 3) {
                selectedImageBytes3 = null;
                selectedImageName3 = null;
                pic3Ctrl.clear();
                removeImage3 = true;
              }
            });
          }

          void confirmClearSlot(int slot) {
            showDialog(
              context: context,
              builder: (confirmCtx) => AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Remove Photo?'),
                  ],
                ),
                content: Text(
                  'Are you sure you want to remove Photo $slot? If you save the package, this photo will be unlinked and deleted from storage.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(confirmCtx),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(confirmCtx);
                      clearSlot(slot);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            );
          }

          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  existing == null ? Icons.add_to_photos_outlined : Icons.edit_note_outlined,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 8),
                Text(existing == null ? 'Add New Tour Package' : 'Edit Tour Package'),
              ],
            ),
            content: SizedBox(
              width: isCompact ? double.maxFinite : 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Package Name *',
                        hintText: 'e.g. Inle Lake & Kalaw Trek',
                        prefixIcon: Icon(Icons.tour_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (isCompact) ...[
                      DropdownButtonFormField<int>(
                        initialValue: sortedCategories.any((c) => c.id == selectedCatId) ? selectedCatId : (sortedCategories.isNotEmpty ? sortedCategories.first.id : null),
                        decoration: const InputDecoration(labelText: 'Category *', prefixIcon: Icon(Icons.category_outlined)),
                        items: sortedCategories.map((c) {
                          return DropdownMenuItem<int>(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis));
                        }).toList(),
                        onChanged: isUploading ? null : (val) {
                          if (val != null) {
                            setDialogState(() => selectedCatId = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: (filteredSubs.isNotEmpty ? filteredSubs : sortedSubcategories).any((s) => s.id == selectedSubId)
                            ? selectedSubId
                            : (filteredSubs.isNotEmpty ? filteredSubs.first.id : null),
                        decoration: const InputDecoration(labelText: 'Destination *', prefixIcon: Icon(Icons.place_outlined)),
                        items: (filteredSubs.isNotEmpty ? filteredSubs : sortedSubcategories).map((s) {
                          return DropdownMenuItem<int>(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis));
                        }).toList(),
                        onChanged: isUploading ? null : (val) {
                          if (val != null) {
                            setDialogState(() => selectedSubId = val);
                          }
                        },
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: sortedCategories.any((c) => c.id == selectedCatId) ? selectedCatId : (sortedCategories.isNotEmpty ? sortedCategories.first.id : null),
                              decoration: const InputDecoration(labelText: 'Category *', prefixIcon: Icon(Icons.category_outlined)),
                              items: sortedCategories.map((c) {
                                return DropdownMenuItem<int>(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis));
                              }).toList(),
                              onChanged: isUploading ? null : (val) {
                                if (val != null) {
                                  setDialogState(() => selectedCatId = val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: (filteredSubs.isNotEmpty ? filteredSubs : sortedSubcategories).any((s) => s.id == selectedSubId)
                                  ? selectedSubId
                                  : (filteredSubs.isNotEmpty ? filteredSubs.first.id : null),
                              decoration: const InputDecoration(labelText: 'Destination *', prefixIcon: Icon(Icons.place_outlined)),
                              items: (filteredSubs.isNotEmpty ? filteredSubs : sortedSubcategories).map((s) {
                                return DropdownMenuItem<int>(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis));
                              }).toList(),
                              onChanged: isUploading ? null : (val) {
                                if (val != null) {
                                  setDialogState(() => selectedSubId = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (isCompact) ...[
                      TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Price (MMK) *', hintText: '250000', prefixIcon: Icon(Icons.payments_outlined)),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: daysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Duration (Days) *', hintText: '3', prefixIcon: Icon(Icons.calendar_today_outlined)),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: priceCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Price (MMK) *', hintText: '250000', prefixIcon: Icon(Icons.payments_outlined)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: daysCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Duration (Days) *', hintText: '3', prefixIcon: Icon(Icons.calendar_today_outlined)),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: advanceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Advance Deposit (MMK) - optional',
                        hintText: 'Empty = use global, 0 = no advance',
                        helperText:
                            'Fixed deposit for this package. Leave empty to use the global setting, or 0 to disable advance payment.',
                        helperMaxLines: 3,
                        prefixIcon: Icon(Icons.savings_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 3 Photos Section
                    Row(
                      children: [
                        const Icon(Icons.photo_library_outlined, size: 18, color: AppTheme.primary),
                        const SizedBox(width: 8),
                        const Text(
                          'Tour Package Photos (Up to 3 Images)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimary),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withAlpha(20),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Slot $activeSlot of 3',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // 3 Slot Selector Tabs
                    Row(
                      children: [
                        _buildSlotTab(
                          slot: 1,
                          label: 'Image 1',
                          subtitle: 'Cover *',
                          isSelected: activeSlot == 1,
                          bytes: selectedImageBytes1,
                          existingUrl: removeImage1 ? null : existing?.pictureUrl,
                          onTap: () => setDialogState(() => activeSlot = 1),
                        ),
                        const SizedBox(width: 8),
                        _buildSlotTab(
                          slot: 2,
                          label: 'Image 2',
                          subtitle: 'Gallery',
                          isSelected: activeSlot == 2,
                          bytes: selectedImageBytes2,
                          existingUrl: removeImage2 ? null : existing?.picture2Url,
                          onTap: () => setDialogState(() => activeSlot = 2),
                        ),
                        const SizedBox(width: 8),
                        _buildSlotTab(
                          slot: 3,
                          label: 'Image 3',
                          subtitle: 'Gallery',
                          isSelected: activeSlot == 3,
                          bytes: selectedImageBytes3,
                          existingUrl: removeImage3 ? null : existing?.picture3Url,
                          onTap: () => setDialogState(() => activeSlot = 3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Active Slot Detailed Preview & Control Box
                    Builder(
                      builder: (_) {
                        final currentBytes = getSlotBytes(activeSlot);
                        final currentName = getSlotName(activeSlot);
                        final currentExistingUrl = getSlotExistingUrl(activeSlot);
                        final hasAnyImage = currentBytes != null || (currentExistingUrl != null && currentExistingUrl.isNotEmpty);

                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Slot Subheader
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      activeSlot == 1 ? Icons.star_rounded : Icons.photo_outlined,
                                      size: 16,
                                      color: activeSlot == 1 ? Colors.amber.shade700 : AppTheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        activeSlot == 1
                                            ? 'Slot 1: Cover Picture (Primary Display)'
                                            : 'Slot $activeSlot: Gallery Picture $activeSlot',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                      ),
                                    ),
                                    if (hasAnyImage)
                                      TextButton.icon(
                                        onPressed: isUploading ? null : () => confirmClearSlot(activeSlot),
                                        icon: const Icon(Icons.delete_outline, size: 14, color: Colors.red),
                                        label: const Text('Clear', style: TextStyle(fontSize: 11, color: Colors.red)),
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              // Image Preview Body
                              if (currentBytes != null) ...[
                                // Newly Picked Local Image
                                ClipRect(
                                  child: Image.memory(
                                    currentBytes,
                                    height: 150,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  color: Colors.green.shade50,
                                  child: Row(
                                    children: [
                                      const Icon(Icons.check_circle, color: Colors.green, size: 16),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'New: ${currentName ?? "image.jpg"} (ready to upload)',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: isUploading ? null : () => pickImageForSlot(activeSlot),
                                        child: const Text('Change', style: TextStyle(fontSize: 11)),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else if (currentExistingUrl != null && currentExistingUrl.isNotEmpty) ...[
                                // Existing Image from Firebase Storage
                                ClipRect(
                                  child: Image.network(
                                    currentExistingUrl,
                                    height: 150,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      height: 110,
                                      color: Colors.grey.shade100,
                                      child: const Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.broken_image_outlined, color: Colors.grey, size: 30),
                                            SizedBox(height: 4),
                                            Text('Image not found in storage', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  color: Colors.grey.shade100,
                                  child: Row(
                                    children: [
                                      const Icon(Icons.cloud_done_outlined, color: AppTheme.primary, size: 16),
                                      const SizedBox(width: 6),
                                      const Expanded(
                                        child: Text(
                                          'Current image (Stored in Firebase)',
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                        ),
                                      ),
                                      ElevatedButton.icon(
                                        onPressed: isUploading ? null : () => pickImageForSlot(activeSlot),
                                        icon: const Icon(Icons.refresh, size: 12),
                                        label: const Text('Change', style: TextStyle(fontSize: 11)),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppTheme.primary,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                // Empty Slot -> Tap to Pick
                                InkWell(
                                  onTap: isUploading ? null : () => pickImageForSlot(activeSlot),
                                  child: Container(
                                    height: 110,
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primary.withAlpha(25),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.add_photo_alternate_outlined, size: 24, color: AppTheme.primary),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Click to select Photo $activeSlot from device',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textPrimary),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Uploaded to Cloudinary (packages preset)',
                                          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 14),
                    TextField(
                      controller: detailCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Detailed Description & Itinerary *',
                        hintText: 'Include hotel, transport, meals, and highlights...',
                        prefixIcon: Icon(Icons.description_outlined),
                      ),
                    ),

                    const SizedBox(height: 10),
                    // Advanced / Manual URL toggle
                    InkWell(
                      onTap: () => setDialogState(() => showManualUrl = !showManualUrl),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              showManualUrl ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                              size: 16,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              showManualUrl ? 'Hide manual picture URLs' : 'Or specify picture filenames / external URLs manually',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade700, decoration: TextDecoration.underline),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showManualUrl) ...[
                      const SizedBox(height: 6),
                      TextField(
                        controller: pic1Ctrl,
                        decoration: const InputDecoration(
                          labelText: 'Photo 1 (Cover) filename or URL',
                          hintText: 'e.g. Island.jpg or https://...',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: pic2Ctrl,
                        decoration: const InputDecoration(
                          labelText: 'Photo 2 filename or URL',
                          hintText: 'e.g. Island_2.jpg or https://...',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: pic3Ctrl,
                        decoration: const InputDecoration(
                          labelText: 'Photo 3 filename or URL',
                          hintText: 'e.g. Island_3.jpg or https://...',
                          isDense: true,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    // Partner Hotels & Default Express Vehicle
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50.withAlpha(110),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade100),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.hotel_outlined,
                                  size: 17, color: AppTheme.primary),
                              SizedBox(width: 6),
                              Text(
                                'Partner Hotels (User Selectable)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Choose hotels tourists can select for this tour (leave empty to auto-match destination hotels).',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (allHotels.isEmpty)
                            Text(
                              'No partner hotels created yet. Add hotels in the "Hotels" sidebar tab.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.orange.shade800,
                              ),
                            )
                          else ...[
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: allHotels.map((h) {
                                final isPicked = selectedHotelIds.contains(h.id);
                                final priceTag = h.isIncluded
                                    ? 'Included'
                                    : '+${Formatters.formatCurrency(h.extraPrice)}';
                                return FilterChip(
                                  label: Text(
                                    '${h.name} ($priceTag)',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  selected: isPicked,
                                  selectedColor: AppTheme.primary.withAlpha(35),
                                  onSelected: isUploading
                                      ? null
                                      : (val) {
                                          setDialogState(() {
                                            if (val) {
                                              selectedHotelIds.add(h.id);
                                              defaultHotelId ??= h.id;
                                            } else {
                                              selectedHotelIds.remove(h.id);
                                              if (defaultHotelId == h.id) {
                                                defaultHotelId =
                                                    selectedHotelIds.isNotEmpty
                                                        ? selectedHotelIds.first
                                                        : null;
                                              }
                                            }
                                          });
                                        },
                                );
                              }).toList(),
                            ),
                            if (selectedHotelIds.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              DropdownButtonFormField<int?>(
                                initialValue:
                                    selectedHotelIds.contains(defaultHotelId)
                                        ? defaultHotelId
                                        : selectedHotelIds.first,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Default Pre-Selected Hotel',
                                  isDense: true,
                                ),
                                items: allHotels
                                    .where(
                                      (h) => selectedHotelIds.contains(h.id),
                                    )
                                    .map(
                                      (h) => DropdownMenuItem<int?>(
                                        value: h.id,
                                        child: Text(
                                          '${h.name} (${h.isIncluded ? 'Included' : '+${Formatters.formatCurrency(h.extraPrice)}/pax'})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: isUploading
                                    ? null
                                    : (val) => setDialogState(
                                        () => defaultHotelId = val,
                                      ),
                              ),
                            ],
                          ],
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int?>(
                            initialValue: expressVehicles
                                    .any((v) => v.id == defaultVehicleId)
                                ? defaultVehicleId
                                : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText:
                                  'Default Express Coach (Scheduled Departures)',
                              prefixIcon: Icon(
                                Icons.directions_bus_outlined,
                                size: 18,
                              ),
                              isDense: true,
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('None / Assign per Departure Date'),
                              ),
                              ...expressVehicles.map(
                                (v) => DropdownMenuItem<int?>(
                                  value: v.id,
                                  child: Text(
                                    '${v.name} — ${v.seatLayout} (${v.bookableSeatCount} seats)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: isUploading
                                ? null
                                : (val) => setDialogState(
                                    () => defaultVehicleId = val,
                                  ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: isPopular ? Colors.amber.shade50 : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isPopular ? Colors.amber.shade400 : Colors.grey.shade300,
                        ),
                      ),
                      child: SwitchListTile(
                        value: isPopular,
                        onChanged: isUploading ? null : (val) => setDialogState(() => isPopular = val),
                        title: Row(
                          children: [
                            Icon(
                              isPopular ? Icons.star : Icons.star_border,
                              color: isPopular ? Colors.amber.shade800 : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Feature on Home Screen',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        subtitle: const Text(
                          'Shown in Popular Tour Packages on Tourist Home Screen',
                          style: TextStyle(fontSize: 11),
                        ),
                        activeThumbColor: Colors.amber.shade800,
                        activeTrackColor: Colors.amber.shade200,
                        dense: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isUploading ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isUploading
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                        final days = int.tryParse(daysCtrl.text.trim()) ?? 1;
                        final detail = detailCtrl.text.trim();
                        final advanceText = advanceCtrl.text.trim();
                        final int? advanceAmount =
                            advanceText.isEmpty ? null : int.tryParse(advanceText);

                        if (advanceText.isNotEmpty &&
                            (advanceAmount == null || advanceAmount < 0)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Advance deposit must be 0 or a positive number.')),
                          );
                          return;
                        }

                        if (name.isEmpty || price <= 0 || detail.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please fill all required fields correctly.')),
                          );
                          return;
                        }

                        setDialogState(() => isUploading = true);

                        try {
                          final repo = ref.read(packageRepositoryProvider);

                          // 1. Process Image Slot 1
                          String? finalPicture1 = removeImage1 ? null : existing?.picture1;
                          if (selectedImageBytes1 != null) {
                            final uploadedUrl = await repo.uploadImage(
                              bytes: selectedImageBytes1!,
                              originalName: selectedImageName1 ?? 'pkg1.jpg',
                              bucket: 'packages',
                              prefix: 'pkg1',
                            );
                            finalPicture1 = uploadedUrl;
                          } else if (pic1Ctrl.text.trim().isNotEmpty) {
                            finalPicture1 = pic1Ctrl.text.trim();
                          }

                          // 2. Process Image Slot 2
                          String? finalPicture2 = removeImage2 ? null : existing?.picture2;
                          if (selectedImageBytes2 != null) {
                            final uploadedUrl = await repo.uploadImage(
                              bytes: selectedImageBytes2!,
                              originalName: selectedImageName2 ?? 'pkg2.jpg',
                              bucket: 'packages',
                              prefix: 'pkg2',
                            );
                            finalPicture2 = uploadedUrl;
                          } else if (pic2Ctrl.text.trim().isNotEmpty) {
                            finalPicture2 = pic2Ctrl.text.trim();
                          }

                          // 3. Process Image Slot 3
                          String? finalPicture3 = removeImage3 ? null : existing?.picture3;
                          if (selectedImageBytes3 != null) {
                            final uploadedUrl = await repo.uploadImage(
                              bytes: selectedImageBytes3!,
                              originalName: selectedImageName3 ?? 'pkg3.jpg',
                              bucket: 'packages',
                              prefix: 'pkg3',
                            );
                            finalPicture3 = uploadedUrl;
                          } else if (pic3Ctrl.text.trim().isNotEmpty) {
                            finalPicture3 = pic3Ctrl.text.trim();
                          }

                          final cat = categories.firstWhere(
                            (c) => c.id == selectedCatId,
                            orElse: () => CategoryModel(id: selectedCatId, name: ''),
                          );

                          // Create or Update Package in Cloud Firestore
                          if (existing == null) {
                            final newPkg = PackageModel(
                              id: 0,
                              name: name,
                              categoryId: selectedCatId,
                              subcategoryId: selectedSubId,
                              price: price,
                              picture1: finalPicture1,
                              picture2: finalPicture2,
                              picture3: finalPicture3,
                              detail: detail,
                              noOfDays: days,
                              categoryName: cat.name,
                              isPopular: isPopular,
                              hotelIds: selectedHotelIds.toList(),
                              defaultHotelId:
                                  selectedHotelIds.contains(defaultHotelId)
                                      ? defaultHotelId
                                      : (selectedHotelIds.isNotEmpty
                                          ? selectedHotelIds.first
                                          : null),
                              defaultVehicleId: defaultVehicleId,
                              advanceAmount: advanceAmount,
                            );
                            await ref.read(adminPackagesProvider.notifier).addPackage(newPkg);
                            if (dialogCtx.mounted) {
                              Navigator.pop(dialogCtx);
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Tour Package created with up to 3 images!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } else {
                            final oldPicture1 = existing.picture1;
                            final oldPicture2 = existing.picture2;
                            final oldPicture3 = existing.picture3;

                            final updated = PackageModel(
                              id: existing.id,
                              name: name,
                              categoryId: selectedCatId,
                              subcategoryId: selectedSubId,
                              price: price,
                              picture1: finalPicture1,
                              picture2: finalPicture2,
                              picture3: finalPicture3,
                              detail: detail,
                              noOfDays: days,
                              categoryName: cat.name,
                              isPopular: isPopular,
                              hotelIds: selectedHotelIds.toList(),
                              defaultHotelId:
                                  selectedHotelIds.contains(defaultHotelId)
                                      ? defaultHotelId
                                      : (selectedHotelIds.isNotEmpty
                                          ? selectedHotelIds.first
                                          : null),
                              defaultVehicleId: defaultVehicleId,
                              advanceAmount: advanceAmount,
                            );
                            await ref.read(adminPackagesProvider.notifier).updatePackage(updated);

                            // Clean up old images from Firebase Storage if replaced or cleared to save storage
                            if (oldPicture1 != null && oldPicture1.isNotEmpty && oldPicture1 != finalPicture1) {
                              await repo.deleteImage(
                                imageUrlOrPath: oldPicture1,
                                bucket: 'packages',
                              );
                            }
                            if (oldPicture2 != null && oldPicture2.isNotEmpty && oldPicture2 != finalPicture2) {
                              await repo.deleteImage(
                                imageUrlOrPath: oldPicture2,
                                bucket: 'packages',
                              );
                            }
                            if (oldPicture3 != null && oldPicture3.isNotEmpty && oldPicture3 != finalPicture3) {
                              await repo.deleteImage(
                                imageUrlOrPath: oldPicture3,
                                bucket: 'packages',
                              );
                            }

                            if (dialogCtx.mounted) {
                              Navigator.pop(dialogCtx);
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Tour Package updated! Old images cleaned from storage.'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          setDialogState(() => isUploading = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error: $e'),
                                backgroundColor: Colors.red,
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: isUploading
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          ),
                          SizedBox(width: 8),
                          Text('Uploading...'),
                        ],
                      )
                    : Text(existing == null ? 'Create Package' : 'Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeletePackage(PackageModel p) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Package?'),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${p.name}"? This action cannot be undone and will permanently remove this tour package and all its photos from storage.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final oldPicture1 = p.picture1;
                final oldPicture2 = p.picture2;
                final oldPicture3 = p.picture3;
                await ref.read(adminPackagesProvider.notifier).deletePackage(p.id);

                // Clean up images from Firebase Storage
                final repo = ref.read(packageRepositoryProvider);
                if (oldPicture1 != null && oldPicture1.isNotEmpty) {
                  await repo.deleteImage(imageUrlOrPath: oldPicture1, bucket: 'packages');
                }
                if (oldPicture2 != null && oldPicture2.isNotEmpty) {
                  await repo.deleteImage(imageUrlOrPath: oldPicture2, bucket: 'packages');
                }
                if (oldPicture3 != null && oldPicture3.isNotEmpty) {
                  await repo.deleteImage(imageUrlOrPath: oldPicture3, bucket: 'packages');
                }

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Package "${p.name}" deleted.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to delete package: $e'),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
