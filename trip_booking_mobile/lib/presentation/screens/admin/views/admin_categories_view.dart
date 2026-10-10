import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../state/admin_providers.dart';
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
              tabs: const [
                Tab(text: 'Categories (Tour Types)'),
                Tab(text: 'Subcategories (Regional Destinations)'),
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
                  data: (cats) => _buildCategoriesList(cats),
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

  Widget _buildCategoriesList(List<CategoryModel> cats) {
    if (cats.isEmpty) {
      return const Center(child: Text('No categories available.'));
    }

    return ListView.builder(
      itemCount: cats.length,
      itemBuilder: (ctx, i) {
        final c = cats[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.primary.withAlpha(25),
              child: Text('${c.id}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary)),
            ),
            title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Text('Category ID: ${c.id}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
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

    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth > 750;

      return GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isWide ? 2 : 1,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          mainAxisExtent: 140,
        ),
        itemCount: subs.length,
        itemBuilder: (ctx, i) {
          final s = subs[i];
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

              if (existing == null) {
                await ref.read(adminCategoriesProvider.notifier).addCategory(name);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Category added!')));
                }
              } else {
                await ref.read(adminCategoriesProvider.notifier).updateCategory(existing.id, name);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Category updated!')));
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

    int selectedCatId = existing?.categoryId ?? (categories.isNotEmpty ? categories.first.id : 1);

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Subcategory Destination' : 'Edit Destination'),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Destination Name *', hintText: 'e.g. Beach Relax in Ngapali'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedCatId,
                    decoration: const InputDecoration(labelText: 'Belongs to Category *'),
                    items: categories.map((c) {
                      return DropdownMenuItem<int>(value: c.id, child: Text(c.name));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedCatId = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: picCtrl,
                    decoration: const InputDecoration(labelText: 'Picture File / URL', hintText: 'e.g. Ngapali.jpg or https://...'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: detailCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Region / Description', hintText: 'e.g. Rakhine State, Western Myanmar'),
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
                if (name.isEmpty) return;
                Navigator.pop(dialogCtx);

                if (existing == null) {
                  final newSub = SubcategoryModel(
                    id: 0,
                    name: name,
                    categoryId: selectedCatId,
                    picture: picCtrl.text.trim().isNotEmpty ? picCtrl.text.trim() : null,
                    detail: detailCtrl.text.trim(),
                  );
                  await ref.read(adminSubcategoriesProvider.notifier).addSubcategory(newSub);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Destination added!')));
                  }
                } else {
                  final updated = SubcategoryModel(
                    id: existing.id,
                    name: name,
                    categoryId: selectedCatId,
                    picture: picCtrl.text.trim().isNotEmpty ? picCtrl.text.trim() : existing.picture,
                    detail: detailCtrl.text.trim(),
                  );
                  await ref.read(adminSubcategoriesProvider.notifier).updateSubcategory(updated);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Destination updated!')));
                  }
                }
              },
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteCategory(CategoryModel c) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category?'),
        content: Text('Are you sure you want to delete "${c.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(adminCategoriesProvider.notifier).deleteCategory(c.id);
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
        title: const Text('Delete Destination?'),
        content: Text('Are you sure you want to delete "${s.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(adminSubcategoriesProvider.notifier).deleteSubcategory(s.id);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
