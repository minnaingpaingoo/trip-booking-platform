import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../utils/app_image_picker.dart';
import '../../../../state/admin_providers.dart';
import '../../../../state/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/subcategory_model.dart';

class AdminCategoriesView extends ConsumerStatefulWidget {
  const AdminCategoriesView({super.key});

  @override
  ConsumerState<AdminCategoriesView> createState() => _AdminCategoriesViewState();
}

class _AdminCategoriesViewState extends ConsumerState<AdminCategoriesView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(adminCategoriesProvider);
    final subcategoriesAsync = ref.watch(adminSubcategoriesProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    final categories = categoriesAsync.asData?.value ?? [];

    return Padding(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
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
                    'Categories & Destinations',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                  ),
                  Text(
                    'Manage tour categories and regional subcategory destinations',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () {
                  if (_tabController.index == 0) {
                    _showCategoryDialog(null);
                  } else {
                    _showSubcategoryDialog(null, categories);
                  }
                },
                icon: const Icon(Icons.add, size: 18),
                label: Text(_tabController.index == 0 ? 'Add Category' : 'Add Destination'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tabs
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              onTap: (_) => setState(() {}),
              indicator: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey.shade700,
              tabs: [
                Tab(text: isWide ? 'Categories (Tour Types)' : 'Categories'),
                Tab(text: isWide ? 'Subcategories (Regional Destinations)' : 'Destinations'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tab Bar View
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Categories Tab
                categoriesAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (cats) => _buildCategoriesList(cats, subcategoriesAsync.asData?.value ?? const []),
                ),

                // 2. Subcategories Tab
                subcategoriesAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (subs) => _buildSubcategoriesList(subs, categories),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesList(List<CategoryModel> cats, List<SubcategoryModel> subs) {
    if (cats.isEmpty) {
      return const Center(child: Text('No categories available.'));
    }

    final sortedCats = List<CategoryModel>.from(cats)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return ListView.builder(
      itemCount: sortedCats.length,
      itemBuilder: (ctx, i) {
        final c = sortedCats[i];
        final destCount = subs.where((s) => s.categoryId == c.id).length;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.primary.withAlpha(25),
              child: const Icon(Icons.category_outlined, color: AppTheme.primary, size: 20),
            ),
            title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Text(
              '$destCount destination${destCount == 1 ? '' : 's'}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit Category',
                  icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                  onPressed: () => _showCategoryDialog(c),
                ),
                IconButton(
                  tooltip: 'Delete Category',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _confirmDeleteCategory(c),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSubcategoriesList(List<SubcategoryModel> subs, List<CategoryModel> categories) {
    if (subs.isEmpty) {
      return const Center(child: Text('No subcategories available.'));
    }

    final sortedSubs = List<SubcategoryModel>.from(subs)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth > 750;

      return GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isWide ? 2 : 1,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          mainAxisExtent: 140,
        ),
        itemCount: sortedSubs.length,
        itemBuilder: (ctx, i) {
          final s = sortedSubs[i];
          final cat = categories.firstWhere((c) => c.id == s.categoryId, orElse: () => CategoryModel(id: s.categoryId, name: 'Category #${s.categoryId}'));

          return Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Picture thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 90,
                      height: double.infinity,
                      color: Colors.grey.shade200,
                      child: s.pictureUrl != null
                          ? Image.network(
                              s.pictureUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, color: Colors.grey),
                            )
                          : const Icon(Icons.landscape, color: Colors.grey),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.secondary.withAlpha(30),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            cat.name,
                            style: const TextStyle(color: Color(0xFF028A66), fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (s.detail != null && s.detail!.isNotEmpty)
                          Text(
                            s.detail!,
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),

                  // Actions
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Edit Destination',
                        icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.blue),
                        onPressed: () => _showSubcategoryDialog(s, categories),
                      ),
                      IconButton(
                        tooltip: 'Delete Destination',
                        icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                        onPressed: () => _confirmDeleteSubcategory(s),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }

  void _showCategoryDialog(CategoryModel? existing) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(existing == null ? 'Add Tour Category' : 'Edit Category'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Category Name *', hintText: 'e.g. Cultural & Heritage Tours'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(dialogCtx);

              try {
                if (existing == null) {
                  await ref.read(adminCategoriesProvider.notifier).addCategory(name);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Category added successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } else {
                  await ref.read(adminCategoriesProvider.notifier).updateCategory(existing.id, name);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Category updated successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
              } catch (e) {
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
            child: Text(existing == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  void _showSubcategoryDialog(SubcategoryModel? existing, List<CategoryModel> categories) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final picCtrl = TextEditingController(text: existing?.picture ?? '');
    final detailCtrl = TextEditingController(text: existing?.detail ?? '');

    final sortedCategories = List<CategoryModel>.from(categories)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    int selectedCatId = existing?.categoryId ?? (sortedCategories.isNotEmpty ? sortedCategories.first.id : 1);

    Uint8List? selectedImageBytes;
    String? selectedImageName;
    bool isUploading = false;
    bool showManualUrl = false;

    showDialog(
      context: context,
      barrierDismissible: !isUploading,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isNarrow = MediaQuery.of(context).size.width < 500;

          Future<void> pickNewImage() async {
            try {
              final result = await pickImageFromDevice();
              if (result != null) {
                setDialogState(() {
                  selectedImageBytes = result.bytes;
                  selectedImageName = result.name;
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

          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  existing == null ? Icons.add_photo_alternate_outlined : Icons.edit_location_alt_outlined,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 8),
                Text(existing == null ? 'Add Subcategory Destination' : 'Edit Destination'),
              ],
            ),
            content: SizedBox(
              width: isNarrow ? double.maxFinite : 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Destination Name *',
                        hintText: 'e.g. Beach Relax in Ngapali',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: sortedCategories.any((c) => c.id == selectedCatId) ? selectedCatId : (sortedCategories.isNotEmpty ? sortedCategories.first.id : null),
                      decoration: const InputDecoration(
                        labelText: 'Belongs to Category *',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: sortedCategories.map((c) {
                        return DropdownMenuItem<int>(value: c.id, child: Text(c.name));
                      }).toList(),
                      onChanged: isUploading ? null : (val) {
                        if (val != null) setDialogState(() => selectedCatId = val);
                      },
                    ),
                    const SizedBox(height: 18),

                    // Destination Image Section
                    const Text(
                      'Destination Picture',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 6),

                    // Preview Container
                    if (selectedImageBytes != null) ...[
                      // 1. Newly Picked Image Preview
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.shade400, width: 2),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                              child: Image.memory(
                                selectedImageBytes!,
                                height: 160,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              color: Colors.green.shade50,
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle, color: Colors.green, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'New: ${selectedImageName ?? "image.jpg"} (ready to upload)',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove / Revert',
                                    icon: const Icon(Icons.close, size: 18, color: Colors.red),
                                    onPressed: isUploading
                                        ? null
                                        : () {
                                            setDialogState(() {
                                              selectedImageBytes = null;
                                              selectedImageName = null;
                                            });
                                          },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: isUploading ? null : pickNewImage,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Pick Different Image', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ] else if (existing?.pictureUrl != null && existing!.pictureUrl!.isNotEmpty) ...[
                      // 2. Existing Image from Firebase Storage
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                              child: Image.network(
                                existing.pictureUrl!,
                                height: 160,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  height: 130,
                                  color: Colors.grey.shade100,
                                  child: const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.broken_image_outlined, color: Colors.grey, size: 36),
                                        SizedBox(height: 6),
                                        Text('Current image not found in storage', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              color: Colors.grey.shade100,
                              child: Row(
                                children: [
                                  const Icon(Icons.cloud_done_outlined, color: AppTheme.primary, size: 18),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Current Image (Stored in Firebase)',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                    ),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: isUploading ? null : pickNewImage,
                                    icon: const Icon(Icons.photo_library_outlined, size: 14),
                                    label: const Text('Change', style: TextStyle(fontSize: 12)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      // 3. No Image Yet: Tap to pick
                      InkWell(
                        onTap: isUploading ? null : pickNewImage,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 120,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300, width: 1.5),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withAlpha(25),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.add_photo_alternate_outlined, size: 28, color: AppTheme.primary),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Click to select picture from device',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Uploaded directly to Firebase Storage (packages folder)',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    TextField(
                      controller: detailCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Region / Description',
                        hintText: 'e.g. Rakhine State, Western Myanmar. Known for untouched white sand beaches...',
                        prefixIcon: Icon(Icons.info_outline),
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
                              showManualUrl ? 'Hide manual picture URL' : 'Or specify picture filename / external URL manually',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade700, decoration: TextDecoration.underline),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showManualUrl) ...[
                      const SizedBox(height: 6),
                      TextField(
                        controller: picCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Picture filename or URL',
                          hintText: 'e.g. Ngapali.jpg or https://...',
                          isDense: true,
                        ),
                      ),
                    ],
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
                        if (name.isEmpty) return;

                        setDialogState(() => isUploading = true);

                        try {
                          String? finalPicture = existing?.picture;

                          // 1. If user selected a new local image, upload to Firebase Storage
                          if (selectedImageBytes != null) {
                            final repo = ref.read(packageRepositoryProvider);
                            final uploadedUrl = await repo.uploadImage(
                              bytes: selectedImageBytes!,
                              originalName: selectedImageName ?? 'destination.jpg',
                              bucket: 'packages',
                              prefix: 'dest',
                            );
                            finalPicture = uploadedUrl;
                          } else if (picCtrl.text.trim().isNotEmpty) {
                            finalPicture = picCtrl.text.trim();
                          }

                          // 2. Create or Update record in Cloud Firestore
                          if (existing == null) {
                            final newSub = SubcategoryModel(
                              id: 0,
                              name: name,
                              categoryId: selectedCatId,
                              picture: finalPicture,
                              detail: detailCtrl.text.trim(),
                            );
                            await ref.read(adminSubcategoriesProvider.notifier).addSubcategory(newSub);
                            if (dialogCtx.mounted) {
                              Navigator.pop(dialogCtx);
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Destination created and image saved to Firebase Storage!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } else {
                            final oldPicture = existing.picture;
                            final updated = SubcategoryModel(
                              id: existing.id,
                              name: name,
                              categoryId: selectedCatId,
                              picture: finalPicture,
                              detail: detailCtrl.text.trim(),
                            );
                            await ref.read(adminSubcategoriesProvider.notifier).updateSubcategory(updated);

                            // Delete old image from Firebase Storage if the picture was changed
                            if (oldPicture != null && oldPicture.isNotEmpty && oldPicture != finalPicture) {
                              await ref.read(packageRepositoryProvider).deleteImage(
                                imageUrlOrPath: oldPicture,
                                bucket: 'packages',
                              );
                            }

                            if (dialogCtx.mounted) {
                              Navigator.pop(dialogCtx);
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Destination updated successfully!'),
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
                                duration: const Duration(seconds: 5),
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
                    : Text(existing == null ? 'Create' : 'Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteCategory(CategoryModel c) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Category?'),
          ],
        ),
        content: Text('Are you sure you want to delete "${c.name}"? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(adminCategoriesProvider.notifier).deleteCategory(c.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Category "${c.name}" deleted.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to delete category: $e'),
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

  void _confirmDeleteSubcategory(SubcategoryModel s) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Destination?'),
          ],
        ),
        content: Text('Are you sure you want to delete destination "${s.name}"? This action cannot be undone and will remove its image from storage.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final oldPicture = s.picture;
                await ref.read(adminSubcategoriesProvider.notifier).deleteSubcategory(s.id);

                // Clean up destination image from Firebase Storage
                if (oldPicture != null && oldPicture.isNotEmpty) {
                  await ref.read(packageRepositoryProvider).deleteImage(
                    imageUrlOrPath: oldPicture,
                    bucket: 'packages',
                  );
                }

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Destination "${s.name}" deleted.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to delete destination: $e'),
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
