import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/subcategory_model.dart';
import '../../../data/models/package_model.dart';
import '../../../state/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/l10n/app_strings.dart';
import '../../widgets/package_card.dart';
import 'package_detail_screen.dart';

class SubcategoryScreen extends ConsumerStatefulWidget {
  final CategoryModel category;
  final int? initialSubcategoryId;

  const SubcategoryScreen({
    super.key,
    required this.category,
    this.initialSubcategoryId,
  });

  @override
  ConsumerState<SubcategoryScreen> createState() => _SubcategoryScreenState();
}

class _SubcategoryScreenState extends ConsumerState<SubcategoryScreen> {
  static const int _allSubcategoryId = 0;

  late CategoryModel _currentCategory;
  late int _selectedSubcategoryId;
  final ScrollController _tabsScrollController = ScrollController();
  String _searchQuery = '';
  String _sortBy = 'recommended'; // 'recommended', 'price_asc', 'price_desc', 'days'

  @override
  void initState() {
    super.initState();
    _currentCategory = widget.category;
    _selectedSubcategoryId = widget.initialSubcategoryId ?? _allSubcategoryId;
  }

  @override
  void dispose() {
    _tabsScrollController.dispose();
    super.dispose();
  }

  void _scrollToTab(int index) {
    if (!_tabsScrollController.hasClients) return;
    const itemWidth = 140.0;
    final targetOffset = (index * itemWidth) - 60.0;
    _tabsScrollController.animateTo(
      targetOffset.clamp(0.0, _tabsScrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final subcategoriesAsync = ref.watch(subcategoriesProvider(_currentCategory.id));
    final isWide = MediaQuery.of(context).size.width > 500;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: context.surfaceColor,
        foregroundColor: context.textPrimary,
        centerTitle: false,
        title: categoriesAsync.when(
          data: (categories) {
            return PopupMenuButton<CategoryModel>(
              tooltip: context.tr('catalog.sub.switch_category'),
              offset: const Offset(0, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              onSelected: (newCat) {
                if (newCat.id != _currentCategory.id) {
                  setState(() {
                    _currentCategory = newCat;
                    _selectedSubcategoryId = _allSubcategoryId;
                    _searchQuery = '';
                  });
                  _scrollToTab(0);
                }
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      _currentCategory.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down, size: 20, color: AppTheme.primary),
                ],
              ),
              itemBuilder: (context) => categories.map((cat) {
                final isSelected = cat.id == _currentCategory.id;
                return PopupMenuItem<CategoryModel>(
                  value: cat,
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.check_circle : Icons.circle_outlined,
                        size: 18,
                        color: isSelected ? AppTheme.primary : context.textFaint,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        cat.name,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? AppTheme.primary : context.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
          loading: () => Text(
            _currentCategory.name,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          error: (err, stack) => Text(_currentCategory.name),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.sort, color: context.textPrimary),
            tooltip: context.tr('catalog.sub.sort_tooltip'),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (val) => setState(() => _sortBy = val),
            itemBuilder: (context) => [
              _buildSortItem('recommended', context.tr('catalog.sub.sort_recommended'), Icons.auto_awesome),
              _buildSortItem('price_asc', context.tr('catalog.sub.sort_price_asc'), Icons.arrow_upward),
              _buildSortItem('price_desc', context.tr('catalog.sub.sort_price_desc'), Icons.arrow_downward),
              _buildSortItem('days', context.tr('catalog.sub.sort_days'), Icons.schedule),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: subcategoriesAsync.when(
        loading: () => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(context.tr('catalog.sub.loading_destinations'), style: TextStyle(color: context.textFaint)),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text(context.tr('catalog.sub.error_destinations', {'error': '$err'}), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(subcategoriesProvider(_currentCategory.id)),
                  child: Text(context.tr('catalog.sub.retry')),
                ),
              ],
            ),
          ),
        ),
        data: (subcategories) {
          final allTab = SubcategoryModel(
            id: _allSubcategoryId,
            name: context.tr('catalog.sub.all'),
            categoryId: _currentCategory.id,
            detail: context.tr('catalog.sub.all_detail', {'category': _currentCategory.name}),
          );
          final tabItems = <SubcategoryModel>[allTab, ...subcategories];

          // Ensure an active tab is selected (defaulting to "All")
          if (!tabItems.any((s) => s.id == _selectedSubcategoryId)) {
            _selectedSubcategoryId = _allSubcategoryId;
          }

          final selectedSub = tabItems.firstWhere(
            (s) => s.id == _selectedSubcategoryId,
            orElse: () => allTab,
          );

          return Column(
            children: [
              // ==========================================
              // 1. STABLE & PERSISTENT SUBCATEGORY TAB BAR
              // This bar is pinned at the top and never disappears
              // when switching subcategories or loading packages!
              // ==========================================
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(12),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: SizedBox(
                  height: 44,
                  child: ListView.separated(
                    controller: _tabsScrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: tabItems.length,
                    separatorBuilder: (context, sepIndex) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final sub = tabItems[index];
                      final isSelected = sub.id == _selectedSubcategoryId;

                      return _buildStableTab(
                        sub: sub,
                        isAllTab: sub.id == _allSubcategoryId,
                        isSelected: isSelected,
                        onTap: () {
                          if (!isSelected) {
                            setState(() {
                              _selectedSubcategoryId = sub.id;
                            });
                            _scrollToTab(index);
                          }
                        },
                      );
                    },
                  ),
                ),
              ),

              // ==========================================
              // 2. CONTEXT BANNER & PACKAGES LIST AREA (ISOLATED LOADING)
              // Shows live package count + destination context while
              // the top tabs stay completely stable!
              // ==========================================
              Expanded(
                child: _buildPackagesSection(
                  selectedSubcategoryId: _selectedSubcategoryId,
                  selectedSubcategoryName: selectedSub.id == _allSubcategoryId
                      ? _currentCategory.name
                      : selectedSub.name,
                  selectedSubcategoryDetail: selectedSub.detail,
                  destinationCount: subcategories.length,
                  isWide: isWide,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  PopupMenuItem<String> _buildSortItem(String value, String label, IconData icon) {
    final isSelected = _sortBy == value;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: isSelected ? AppTheme.primary : context.textFaint),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? AppTheme.primary : context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStableTab({
    required SubcategoryModel sub,
    required bool isSelected,
    required VoidCallback onTap,
    bool isAllTab = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [AppTheme.primaryDark, AppTheme.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isSelected ? null : context.subtleFill,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? Colors.transparent : context.borderColor,
              width: 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.primary.withAlpha(80),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isAllTab
                    ? Icons.apps_rounded
                    : (isSelected ? Icons.place : Icons.place_outlined),
                size: 15,
                color: isSelected ? Colors.white : context.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                isAllTab ? context.tr('catalog.sub.all') : sub.name,
                style: TextStyle(
                  color: isSelected ? Colors.white : context.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContextBanner({
    required bool isAllSelected,
    required String? detail,
    required int packageCount,
    required int destinationCount,
  }) {
    final pkgWord = context.tr(packageCount == 1 ? 'catalog.sub.tour_package' : 'catalog.sub.tour_packages');
    final destWord = context.tr(destinationCount == 1 ? 'catalog.sub.destination' : 'catalog.sub.destinations');

    String bannerText;
    if (isAllSelected) {
      bannerText = destinationCount > 0
          ? context.tr('catalog.sub.banner_all_dest', {
              'count': '$packageCount',
              'pkg': pkgWord,
              'category': _currentCategory.name,
              'dest_count': '$destinationCount',
              'dest': destWord,
            })
          : context.tr('catalog.sub.banner_all', {
              'count': '$packageCount',
              'pkg': pkgWord,
              'category': _currentCategory.name,
            });
    } else if (detail != null && detail.trim().isNotEmpty) {
      bannerText = context.tr('catalog.sub.banner_detail', {
        'detail': detail.trim(),
        'count': '$packageCount',
        'pkg': pkgWord,
      });
    } else {
      bannerText = context.tr('catalog.sub.banner_count', {
        'count': '$packageCount',
        'pkg': pkgWord,
      });
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTheme.primary.withAlpha(14),
      child: Row(
        children: [
          Icon(
            isAllSelected ? Icons.explore_outlined : Icons.location_on,
            size: 16,
            color: AppTheme.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              bannerText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: context.isDark ? context.textPrimary : AppTheme.primaryDark,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackagesSection({
    required int selectedSubcategoryId,
    required String selectedSubcategoryName,
    required String? selectedSubcategoryDetail,
    required int destinationCount,
    required bool isWide,
  }) {
    final isAllSelected = selectedSubcategoryId == _allSubcategoryId;
    final packagesAsync = isAllSelected
        ? ref.watch(packagesByCategoryProvider(_currentCategory.id))
        : ref.watch(packagesBySubcategoryProvider(selectedSubcategoryId));

    void invalidateActivePackages() {
      if (isAllSelected) {
        ref.invalidate(packagesByCategoryProvider(_currentCategory.id));
      } else {
        ref.invalidate(packagesBySubcategoryProvider(selectedSubcategoryId));
      }
    }

    return packagesAsync.when(
      loading: () => _buildPackagesSkeleton(selectedSubcategoryName, isWide),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.orange),
              const SizedBox(height: 12),
              Text(context.tr('catalog.sub.failed_packages', {'error': '$err'}), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: invalidateActivePackages,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(context.tr('common.retry')),
              ),
            ],
          ),
        ),
      ),
      data: (packages) {
        // Apply Sorting
        final sortedList = List<PackageModel>.from(packages);
        if (_sortBy == 'price_asc') {
          sortedList.sort((a, b) => a.price.compareTo(b.price));
        } else if (_sortBy == 'price_desc') {
          sortedList.sort((a, b) => b.price.compareTo(a.price));
        } else if (_sortBy == 'days') {
          sortedList.sort((a, b) => a.noOfDays.compareTo(b.noOfDays));
        }

        // Apply Search Filter if any
        final filteredList = _searchQuery.isEmpty
            ? sortedList
            : sortedList.where((p) {
                final q = _searchQuery.toLowerCase();
                return p.name.toLowerCase().contains(q) || p.detail.toLowerCase().contains(q);
              }).toList();

        final banner = _buildContextBanner(
          isAllSelected: isAllSelected,
          detail: selectedSubcategoryDetail,
          packageCount: filteredList.length,
          destinationCount: destinationCount,
        );

        if (filteredList.isEmpty) {
          return Column(
            children: [
              banner,
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: context.surfaceColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(10),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(Icons.luggage_outlined, size: 54, color: context.textFaint),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          context.tr('catalog.sub.no_tours', {'name': selectedSubcategoryName}),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.tr('catalog.sub.no_tours_desc'),
                          style: TextStyle(color: context.textMuted, fontSize: 13, height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            banner,
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  invalidateActivePackages();
                },
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: isWide
                        ? GridView.builder(
                            padding: const EdgeInsets.all(20),
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 420,
                              mainAxisSpacing: 18,
                              crossAxisSpacing: 18,
                              mainAxisExtent: 340,
                            ),
                            itemCount: filteredList.length,
                            itemBuilder: (context, index) {
                              final pkg = filteredList[index];
                              return PackageCard(
                                package: pkg,
                                margin: EdgeInsets.zero,
                                onTap: () => _navigateToDetail(pkg),
                              );
                            },
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredList.length,
                            itemBuilder: (context, index) {
                              final pkg = filteredList[index];
                              return PackageCard(
                                package: pkg,
                                onTap: () => _navigateToDetail(pkg),
                              );
                            },
                          ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPackagesSkeleton(String destinationName, bool isWide) {
    return Column(
      children: [
        // Subtle loading status banner
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
              ),
              const SizedBox(width: 8),
              Text(
                context.tr('catalog.sub.fetching', {'name': destinationName}),
                style: TextStyle(fontSize: 12, color: context.textMuted, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: isWide
                  ? GridView.builder(
                      padding: const EdgeInsets.all(20),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 420,
                        mainAxisSpacing: 18,
                        crossAxisSpacing: 18,
                        mainAxisExtent: 340,
                      ),
                      itemCount: 4,
                      itemBuilder: (context, index) => _buildSkeletonCard(),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: 3,
                      itemBuilder: (context, index) => _buildSkeletonCard(),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 160,
            decoration: BoxDecoration(
              color: context.borderColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 16, width: 180, color: context.borderColor),
                const SizedBox(height: 8),
                Container(height: 12, width: double.infinity, color: context.subtleFill),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(height: 18, width: 100, color: context.borderColor),
                    Container(
                      height: 32,
                      width: 90,
                      decoration: BoxDecoration(
                        color: context.borderColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToDetail(PackageModel pkg) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PackageDetailScreen(package: pkg),
      ),
    );
  }
}
