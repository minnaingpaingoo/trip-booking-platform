import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../state/admin_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/package_model.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/subcategory_model.dart';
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    p.categoryName ?? 'Category #${p.categoryId}',
                    style: const TextStyle(color: AppTheme.primaryDark, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                const Spacer(),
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

  void _showPackageDialog(
    PackageModel? existing,
    List<CategoryModel> categories,
    List<SubcategoryModel> subcategories,
  ) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.price.toString() : '');
    final daysCtrl = TextEditingController(text: existing != null ? existing.noOfDays.toString() : '3');
    final detailCtrl = TextEditingController(text: existing?.detail ?? '');
    final pic1Ctrl = TextEditingController(text: existing?.picture1 ?? '');

    int selectedCatId = existing?.categoryId ?? (categories.isNotEmpty ? categories.first.id : 1);
    int selectedSubId = existing?.subcategoryId ?? (subcategories.isNotEmpty ? subcategories.first.id : 11);

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final filteredSubs = subcategories.where((s) => s.categoryId == selectedCatId).toList();
          if (filteredSubs.isNotEmpty && !filteredSubs.any((s) => s.id == selectedSubId)) {
            selectedSubId = filteredSubs.first.id;
          }

          return AlertDialog(
            title: Text(existing == null ? 'Add New Tour Package' : 'Edit Tour Package'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Package Name *', hintText: 'e.g. Inle Lake & Kalaw Trek'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedCatId,
                            decoration: const InputDecoration(labelText: 'Category *'),
                            items: categories.map((c) {
                              return DropdownMenuItem<int>(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => selectedCatId = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedSubId,
                            decoration: const InputDecoration(labelText: 'Destination *'),
                            items: (filteredSubs.isNotEmpty ? filteredSubs : subcategories).map((s) {
                              return DropdownMenuItem<int>(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => selectedSubId = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Price (MMK) *', hintText: '250000'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: daysCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Duration (Days) *', hintText: '3'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: pic1Ctrl,
                      decoration: const InputDecoration(
                        labelText: 'Cover Image File / URL',
                        hintText: 'e.g. Island.jpg or https://...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: detailCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Detailed Description & Itinerary *',
                        hintText: 'Include hotel, transport, meals, and highlights...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                  final days = int.tryParse(daysCtrl.text.trim()) ?? 1;
                  final detail = detailCtrl.text.trim();
                  final pic1 = pic1Ctrl.text.trim();

                  if (name.isEmpty || price <= 0 || detail.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please fill all required fields correctly.')),
                    );
                    return;
                  }

                  Navigator.pop(dialogCtx);

                  final cat = categories.firstWhere((c) => c.id == selectedCatId, orElse: () => CategoryModel(id: selectedCatId, name: ''));

                  if (existing == null) {
                    final newPkg = PackageModel(
                      id: 0,
                      name: name,
                      categoryId: selectedCatId,
                      subcategoryId: selectedSubId,
                      price: price,
                      picture1: pic1.isNotEmpty ? pic1 : null,
                      detail: detail,
                      noOfDays: days,
                      categoryName: cat.name,
                    );
                    await ref.read(adminPackagesProvider.notifier).addPackage(newPkg);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Package added successfully!')),
                      );
                    }
                  } else {
                    final updated = PackageModel(
                      id: existing.id,
                      name: name,
                      categoryId: selectedCatId,
                      subcategoryId: selectedSubId,
                      price: price,
                      picture1: pic1.isNotEmpty ? pic1 : existing.picture1,
                      picture2: existing.picture2,
                      picture3: existing.picture3,
                      detail: detail,
                      noOfDays: days,
                      categoryName: cat.name,
                    );
                    await ref.read(adminPackagesProvider.notifier).updatePackage(updated);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Package updated successfully!')),
                      );
                    }
                  }
                },
                child: Text(existing == null ? 'Create Package' : 'Save Changes'),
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
        title: const Text('Delete Package?'),
        content: Text('Are you sure you want to delete "${p.name}"? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(adminPackagesProvider.notifier).deletePackage(p.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Package "${p.name}" deleted.')),
                );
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
