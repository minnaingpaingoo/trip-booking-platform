import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../state/admin_providers.dart';
import '../../../../data/models/package_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';

class AdminPopularPackagesView extends ConsumerStatefulWidget {
  const AdminPopularPackagesView({super.key});

  @override
  ConsumerState<AdminPopularPackagesView> createState() =>
      _AdminPopularPackagesViewState();
}

class _AdminPopularPackagesViewState
    extends ConsumerState<AdminPopularPackagesView> {
  final _searchController = TextEditingController();
  // Filter: 0 = All, 1 = Popular Only, 2 = Hidden Only
  int _selectedFilter = 0;
  final Set<int> _togglingIds = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleToggle(PackageModel pkg, bool newValue) async {
    setState(() => _togglingIds.add(pkg.id));

    try {
      final success = await ref
          .read(adminPackagesProvider.notifier)
          .togglePopular(pkg.id, newValue);

      if (mounted && success) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor:
                newValue ? const Color(0xFF06D6A0) : const Color(0xFF1D2A44),
            content: Row(
              children: [
                Icon(
                  newValue ? Icons.star : Icons.visibility_off_outlined,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    newValue
                        ? '⭐ "${pkg.name}" is now featured on the Tourist Home Screen!'
                        : '"${pkg.name}" was removed from the Tourist Home Screen.',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _togglingIds.remove(pkg.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final packagesAsync = ref.watch(adminPackagesProvider);
    final popularCount = ref.watch(adminPopularCountProvider);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Bar with KPI Counter
            Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.stars_rounded,
                          color: Color(0xFFFFB703),
                          size: 28,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Popular Tour Packages',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Turn ON the toggle to showcase a tour package on the Tourist Home Screen.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),

                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Live Popular Counter Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF06D6A0).withAlpha(25),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF06D6A0).withAlpha(120),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Color(0xFF028A66),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$popularCount Live on Home',
                            style: const TextStyle(
                              color: Color(0xFF028A66),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Refresh Button
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh list',
                      onPressed: () {
                        ref.read(adminPackagesProvider.notifier).loadPackages();
                      },
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Search Bar & Filter Chips
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Search Input
                SizedBox(
                  width: 320,
                  height: 44,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search packages by name...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                      ),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),

                // Filter Chips
                ChoiceChip(
                  label: const Text('All Packages'),
                  selected: _selectedFilter == 0,
                  onSelected: (val) {
                    if (val) setState(() => _selectedFilter = 0);
                  },
                ),
                ChoiceChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, size: 14, color: Color(0xFFFFB703)),
                      const SizedBox(width: 4),
                      Text('Popular on Home ($popularCount)'),
                    ],
                  ),
                  selected: _selectedFilter == 1,
                  selectedColor: const Color(0xFF06D6A0).withAlpha(40),
                  onSelected: (val) {
                    if (val) setState(() => _selectedFilter = 1);
                  },
                ),
                ChoiceChip(
                  label: const Text('Hidden from Home'),
                  selected: _selectedFilter == 2,
                  onSelected: (val) {
                    if (val) setState(() => _selectedFilter = 2);
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Packages List with Toggles
            Expanded(
              child: packagesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 12),
                      Text('Error loading packages: $err'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          ref.read(adminPackagesProvider.notifier).loadPackages();
                        },
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),
                data: (allPackages) {
                  // Filter by Search Query
                  final query = _searchController.text.trim().toLowerCase();
                  var filtered = allPackages.where((p) {
                    if (query.isEmpty) return true;
                    return p.name.toLowerCase().contains(query) ||
                        (p.categoryName?.toLowerCase().contains(query) ?? false) ||
                        p.detail.toLowerCase().contains(query);
                  }).toList();

                  // Filter by Popular Status
                  if (_selectedFilter == 1) {
                    filtered = filtered.where((p) => p.isPopular).toList();
                  } else if (_selectedFilter == 2) {
                    filtered = filtered.where((p) => !p.isPopular).toList();
                  }

                  if (filtered.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.travel_explore_outlined,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _selectedFilter == 1
                                ? 'No popular packages selected yet.\nTurn on the toggle for any package to show it on Home!'
                                : 'No packages matched your search.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final pkg = filtered[i];
                      return _buildPopularPackageCard(pkg);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularPackageCard(PackageModel pkg) {
    final isToggling = _togglingIds.contains(pkg.id);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 650;

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          elevation: pkg.isPopular ? 2 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: pkg.isPopular
                  ? const Color(0xFF06D6A0).withAlpha(160)
                  : Colors.grey.shade200,
              width: pkg.isPopular ? 1.5 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: isCompact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildThumbnail(pkg),
                          const SizedBox(width: 14),
                          Expanded(child: _buildDetails(pkg)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildStatusBadge(pkg),
                          _buildToggleControl(pkg, isToggling),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      _buildThumbnail(pkg),
                      const SizedBox(width: 16),
                      Expanded(child: _buildDetails(pkg)),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _buildStatusBadge(pkg),
                          const SizedBox(height: 6),
                          _buildToggleControl(pkg, isToggling),
                        ],
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildThumbnail(PackageModel pkg) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 90,
            height: 75,
            child: pkg.pictureUrl != null
                ? CachedNetworkImage(
                    imageUrl: pkg.pictureUrl!,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.image, color: Colors.grey),
                    ),
                  )
                : Container(
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.image, color: Colors.grey),
                  ),
          ),
        ),
        Positioned(
          bottom: 4,
          left: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(160),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${pkg.noOfDays} Days',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetails(PackageModel pkg) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                pkg.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          Formatters.formatCurrency(pkg.price),
          style: const TextStyle(
            color: AppTheme.primary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          pkg.detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(PackageModel pkg) {
    if (pkg.isPopular) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF06D6A0).withAlpha(25),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF06D6A0).withAlpha(120)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, size: 13, color: Color(0xFF028A66)),
            SizedBox(width: 4),
            Text(
              'Featured on Home',
              style: TextStyle(
                color: Color(0xFF028A66),
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Text(
          'Hidden from Home',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }
  }

  Widget _buildToggleControl(PackageModel pkg, bool isToggling) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          pkg.isPopular ? 'Active' : 'Off',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: pkg.isPopular ? const Color(0xFF028A66) : Colors.grey,
          ),
        ),
        const SizedBox(width: 8),
        isToggling
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Transform.scale(
                scale: 0.9,
                child: Switch.adaptive(
                  value: pkg.isPopular,
                  activeThumbColor: const Color(0xFF06D6A0),
                  activeTrackColor: const Color(0xFF06D6A0).withAlpha(120),
                  inactiveThumbColor: Colors.grey.shade400,
                  inactiveTrackColor: Colors.grey.shade200,
                  onChanged: (newVal) => _handleToggle(pkg, newVal),
                ),
              ),
      ],
    );
  }
}
