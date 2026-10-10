import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/subcategory_model.dart';
import '../../../state/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../widgets/package_card.dart';
import 'package_detail_screen.dart';

class SubcategoryScreen extends ConsumerStatefulWidget {
  final CategoryModel category;

  const SubcategoryScreen({super.key, required this.category});

  @override
  ConsumerState<SubcategoryScreen> createState() => _SubcategoryScreenState();
}

class _SubcategoryScreenState extends ConsumerState<SubcategoryScreen> {
  int? _selectedSubcategoryId;

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(packageRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category.name),
      ),
      body: FutureBuilder<List<SubcategoryModel>>(
        future: repo.getSubcategories(widget.category.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final subcategories = snapshot.data ?? [];
          if (subcategories.isEmpty) {
            return const Center(child: Text('No destinations found for this category.'));
          }

          // Default select the first subcategory
          _selectedSubcategoryId ??= subcategories.first.id;

          return Column(
            children: [
              // Horizontal Subcategory Tabs
              Container(
                height: 52,
                color: Colors.white,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  scrollDirection: Axis.horizontal,
                  itemCount: subcategories.length,
                  separatorBuilder: (context, sepIndex) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final sub = subcategories[index];
                    final isSelected = sub.id == _selectedSubcategoryId;

                    return ChoiceChip(
                      label: Text(sub.name),
                      selected: isSelected,
                      selectedColor: AppTheme.primary,
                      backgroundColor: Colors.grey.shade100,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13,
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _selectedSubcategoryId = sub.id);
                        }
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 1),

              // Packages under Selected Subcategory
              Expanded(
                child: FutureBuilder(
                  future: repo.getPackagesBySubcategory(_selectedSubcategoryId!),
                  builder: (context, pkgSnapshot) {
                    if (pkgSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final packages = pkgSnapshot.data ?? [];
                    if (packages.isEmpty) {
                      return const Center(
                        child: Text('No packages available for this destination.'),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: packages.length,
                      itemBuilder: (context, index) {
                        final pkg = packages[index];
                        return PackageCard(
                          package: pkg,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PackageDetailScreen(package: pkg),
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
          );
        },
      ),
    );
  }
}
