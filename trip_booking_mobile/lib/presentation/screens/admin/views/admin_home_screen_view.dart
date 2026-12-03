import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/home_config_model.dart';
import '../../../../data/services/cloudinary_storage_service.dart';
import '../../../../state/providers.dart';

class AdminHomeScreenView extends ConsumerStatefulWidget {
  const AdminHomeScreenView({super.key});

  @override
  ConsumerState<AdminHomeScreenView> createState() =>
      _AdminHomeScreenViewState();
}

class _AdminHomeScreenViewState extends ConsumerState<AdminHomeScreenView> {
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;

  static const List<String> _bundledSliderAssets = [
    'assets/slider/Bagan1.webp',
    'assets/slider/UPain.jpg',
    'assets/slider/Island2.jpg',
    'assets/slider/Inlay1.jpg',
    'assets/slider/Kyaikhtiyoe1.jpg',
  ];

  Future<void> _saveConfig(
    HomeConfigModel updated, {
    String? successMessage,
  }) async {
    setState(() => _isSaving = true);
    try {
      await ref.read(packageRepositoryProvider).saveHomeConfig(updated);
      ref.invalidate(homeConfigProvider);
      if (mounted && successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update Home Screen settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(homeConfigProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    return Padding(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Error loading Home Screen settings: $e'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(homeConfigProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (config) {
          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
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
                              'Manage Home Screen',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              'Show or hide Home Screen sections and customize Hero Carousel slides in real time',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isSaving) ...[
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            OutlinedButton.icon(
                              onPressed: _isSaving
                                  ? null
                                  : () => _confirmResetDefaults(context),
                              icon: const Icon(Icons.restore, size: 17),
                              label: const Text('Reset Defaults'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // ======================================================
                    // 1. SECTION VISIBILITY (HIDE / UNHIDE)
                    // ======================================================
                    Card(
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary.withAlpha(20),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.visibility_outlined,
                                    color: AppTheme.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Home Screen Sections Visibility',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Toggle switches to hide or unhide sections on the Tourist Home Screen immediately',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            _buildSectionToggleRow(
                              icon: Icons.waving_hand_outlined,
                              title: 'Welcome Banner',
                              subtitle:
                                  '${config.welcomeTitle} — ${config.welcomeSubtitle}',
                              value: config.showWelcomeBanner,
                              onChanged: (val) => _saveConfig(
                                config.copyWith(showWelcomeBanner: val),
                                successMessage: val
                                    ? 'Welcome Banner shown on Home Screen.'
                                    : 'Welcome Banner hidden from Home Screen.',
                              ),
                              trailingAction: IconButton(
                                tooltip: 'Edit Welcome Banner Text',
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 19,
                                  color: AppTheme.primary,
                                ),
                                onPressed: _isSaving
                                    ? null
                                    : () => _showWelcomeEditDialog(
                                        context,
                                        config,
                                      ),
                              ),
                            ),
                            const Divider(height: 1),
                            _buildSectionToggleRow(
                              icon: Icons.view_carousel_outlined,
                              title:
                                  'Hero Section (${config.heroSectionTitle})',
                              subtitle:
                                  '${config.heroSlides.length} active hero slide(s) in the top banner carousel',
                              value: config.showHeroSection,
                              onChanged: (val) => _saveConfig(
                                config.copyWith(showHeroSection: val),
                                successMessage: val
                                    ? 'Hero Section shown on Home Screen.'
                                    : 'Hero Section hidden from Home Screen.',
                              ),
                              trailingAction: IconButton(
                                tooltip: 'Edit Hero Section Title',
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 19,
                                  color: AppTheme.primary,
                                ),
                                onPressed: _isSaving
                                    ? null
                                    : () => _showHeroTitleEditDialog(
                                        context,
                                        config,
                                      ),
                              ),
                            ),
                            const Divider(height: 1),
                            _buildSectionToggleRow(
                              icon: Icons.category_outlined,
                              title: 'Explore by Category',
                              subtitle:
                                  'Horizontal category chips (Family Tours, Hiking, Beach Relax, Island Tours, etc.)',
                              value: config.showCategoriesSection,
                              onChanged: (val) => _saveConfig(
                                config.copyWith(showCategoriesSection: val),
                                successMessage: val
                                    ? 'Categories section shown on Home Screen.'
                                    : 'Categories section hidden from Home Screen.',
                              ),
                            ),
                            const Divider(height: 1),
                            _buildSectionToggleRow(
                              icon: Icons.star_outline_rounded,
                              title: 'Popular Tour Packages',
                              subtitle:
                                  'Featured popular packages grid/list on the Home Screen',
                              value: config.showPopularPackagesSection,
                              onChanged: (val) => _saveConfig(
                                config.copyWith(
                                  showPopularPackagesSection: val,
                                ),
                                successMessage: val
                                    ? 'Popular Tour Packages shown on Home Screen.'
                                    : 'Popular Tour Packages hidden from Home Screen.',
                              ),
                            ),
                            const Divider(height: 1),
                            _buildSectionToggleRow(
                              icon: Icons.campaign_outlined,
                              title: 'Our Sponsors & Partners',
                              subtitle:
                                  'Promotional vendor advertisement slider at the bottom of Home Screen',
                              value: config.showSponsorsSection,
                              onChanged: (val) => _saveConfig(
                                config.copyWith(showSponsorsSection: val),
                                successMessage: val
                                    ? 'Sponsors & Partners shown on Home Screen.'
                                    : 'Sponsors & Partners hidden from Home Screen.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // App Info (Shown in Profile Screen -> About Trip Booking Platform)
                    Card(
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withAlpha(20),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.info_outline,
                                color: AppTheme.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'App Info (Profile Screen)',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Version ${config.appVersion} • Developed by ${config.developedBy}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _isSaving
                                  ? null
                                  : () =>
                                        _showAppInfoEditDialog(context, config),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit'),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Agency Contact Info (Customer Contact sheet + Booking Voucher)
                    Card(
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withAlpha(20),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.support_agent,
                                color: AppTheme.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Contact Trip Agency Info',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${config.agencyName}\n${config.agencyAddress}\n${config.agencyPhone} • ${config.agencyEmail}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Shown in the customer Contact sheet and on Booking Vouchers.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _isSaving
                                  ? null
                                  : () => _showAgencyInfoEditDialog(
                                        context,
                                        config,
                                      ),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit'),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Advance Payment (global deposit settings)
                    Card(
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withAlpha(20),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.savings_outlined,
                                color: AppTheme.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Advance Payment (Deposit)',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    config.advancePaymentEnabled
                                        ? 'ON • Fixed deposit ${Formatters.formatCurrency(config.advanceAmount)} • Balance due ${config.balanceDueDaysBefore} day(s) before departure'
                                        : 'OFF • Customers pay the full amount (packages can still set their own deposit).',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Each package can override the deposit in Tour Packages.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _isSaving
                                  ? null
                                  : () => _showAdvancePaymentEditDialog(
                                        context,
                                        config,
                                      ),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit'),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ======================================================
                    // 2. HERO SECTION SLIDES MANAGER
                    // ======================================================
                    Card(
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 10,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primary.withAlpha(20),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.photo_library_outlined,
                                        color: AppTheme.primary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Hero Section Slides (${config.heroSlides.length})',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          'Section heading: "${config.heroSectionTitle}"',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                ElevatedButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : () => _showHeroSlideDialog(
                                          context,
                                          config,
                                        ),
                                  icon: const Icon(
                                    Icons.add_photo_alternate,
                                    size: 18,
                                  ),
                                  label: const Text('Add Hero Slide'),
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
                            const Divider(height: 24),
                            if (config.heroSlides.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 28,
                                ),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.image_not_supported_outlined,
                                        size: 44,
                                        color: Colors.grey.shade400,
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        'No Hero slides configured yet.',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Add a slide above or click Reset Defaults to restore the 5 default Myanmar slides.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: config.heroSlides.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final slide = config.heroSlides[index];
                                  return _buildHeroSlideCard(
                                    config: config,
                                    slide: slide,
                                    index: index,
                                    isWide: isWide,
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionToggleRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    Widget? trailingAction,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            color: value ? AppTheme.primary : Colors.grey.shade400,
            size: 22,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: value
                            ? AppTheme.textPrimary
                            : Colors.grey.shade600,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: value
                            ? Colors.green.shade50
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: value
                              ? Colors.green.shade300
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: Text(
                        value ? 'Visible' : 'Hidden',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: value
                              ? const Color(0xFF028A66)
                              : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          ?trailingAction,
          Switch(
            value: value,
            activeTrackColor: AppTheme.primary.withAlpha(110),
            activeThumbColor: AppTheme.primary,
            onChanged: _isSaving ? null : onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSlideCard({
    required HomeConfigModel config,
    required HeroSlideModel slide,
    required int index,
    required bool isWide,
  }) {
    final total = config.heroSlides.length;

    Widget buildThumb() {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: isWide ? 160 : 110,
          height: isWide ? 96 : 78,
          color: Colors.blueGrey.shade800,
          child: _buildSlideImage(slide),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildThumb(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withAlpha(20),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Slide #${index + 1}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    if (slide.tag.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.secondary.withAlpha(40),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          slide.tag,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF028A66),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  slide.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  slide.subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    if (index > 0)
                      OutlinedButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => _moveSlide(config, index, index - 1),
                        icon: const Icon(Icons.arrow_upward, size: 14),
                        label: const Text('Up', style: TextStyle(fontSize: 11)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                        ),
                      ),
                    if (index < total - 1)
                      OutlinedButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => _moveSlide(config, index, index + 1),
                        icon: const Icon(Icons.arrow_downward, size: 14),
                        label: const Text(
                          'Down',
                          style: TextStyle(fontSize: 11),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () => _showHeroSlideDialog(
                              context,
                              config,
                              existingIndex: index,
                            ),
                      icon: const Icon(Icons.edit_outlined, size: 14),
                      label: const Text('Edit', style: TextStyle(fontSize: 11)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 30),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () => _confirmDeleteSlide(context, config, index),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 15,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Delete',
                        style: TextStyle(fontSize: 11, color: Colors.red),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 30),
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

  Widget _buildSlideImage(HeroSlideModel slide) {
    if (slide.isAssetImage) {
      return Image.asset(
        slide.imagePath,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Center(
          child: Icon(Icons.landscape, color: Colors.white54, size: 32),
        ),
      );
    }
    final url = slide.resolvedNetworkUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Center(
          child: Icon(Icons.landscape, color: Colors.white54, size: 32),
        ),
      );
    }
    return const Center(
      child: Icon(Icons.landscape, color: Colors.white54, size: 32),
    );
  }

  Future<void> _moveSlide(
    HomeConfigModel config,
    int fromIndex,
    int toIndex,
  ) async {
    final list = List<HeroSlideModel>.from(config.heroSlides);
    final moved = list.removeAt(fromIndex);
    list.insert(toIndex, moved);
    await _saveConfig(
      config.copyWith(heroSlides: list),
      successMessage: 'Hero slide order updated.',
    );
  }

  void _showWelcomeEditDialog(BuildContext context, HomeConfigModel config) {
    final titleCtrl = TextEditingController(text: config.welcomeTitle);
    final subtitleCtrl = TextEditingController(text: config.welcomeSubtitle);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Edit Welcome Banner'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Welcome Heading *',
                  hintText: 'WELCOME TO OUR PLATFORM',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: subtitleCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Welcome Subtitle *',
                  hintText:
                      'We are a leading travel & tour agency across Myanmar',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final title = titleCtrl.text.trim();
              final subtitle = subtitleCtrl.text.trim();
              if (title.isEmpty || subtitle.isEmpty) return;
              Navigator.pop(dialogCtx);
              await _saveConfig(
                config.copyWith(welcomeTitle: title, welcomeSubtitle: subtitle),
                successMessage: 'Welcome Banner updated!',
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAdvancePaymentEditDialog(
    BuildContext context,
    HomeConfigModel config,
  ) {
    var enabled = config.advancePaymentEnabled;
    final amountCtrl = TextEditingController(
      text: config.advanceAmount.toString(),
    );
    final daysCtrl = TextEditingController(
      text: config.balanceDueDaysBefore.toString(),
    );

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Advance Payment (Deposit)'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Allow advance payment'),
                    subtitle: const Text(
                      'Customers can pay a fixed deposit now and the balance later.',
                    ),
                    value: enabled,
                    onChanged: (v) => setDialogState(() => enabled = v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Fixed Deposit Amount (MMK) *',
                      hintText: 'e.g. 50000',
                      prefixIcon: Icon(Icons.savings_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: daysCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Balance due (days before departure) *',
                      hintText: 'e.g. 7',
                      prefixIcon: Icon(Icons.event_available_outlined),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'The deposit is only offered when it is smaller than the booking total. A package can set its own deposit (or 0 to turn it off) in Tour Packages.',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount = int.tryParse(amountCtrl.text.trim());
                final days = int.tryParse(daysCtrl.text.trim());
                if (amount == null || amount <= 0 || days == null || days < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Enter a deposit amount above 0 and a valid number of days.',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogCtx);
                await _saveConfig(
                  config.copyWith(
                    advancePaymentEnabled: enabled,
                    advanceAmount: amount,
                    balanceDueDaysBefore: days,
                  ),
                  successMessage: 'Advance payment settings updated!',
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAgencyInfoEditDialog(BuildContext context, HomeConfigModel config) {    final nameCtrl = TextEditingController(text: config.agencyName);
    final addressCtrl = TextEditingController(text: config.agencyAddress);
    final phoneCtrl = TextEditingController(text: config.agencyPhone);
    final emailCtrl = TextEditingController(text: config.agencyEmail);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Edit Contact Trip Agency Info'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Agency Name *',
                    prefixIcon: Icon(Icons.business),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address *',
                    hintText: 'Opens in Google Maps when tapped',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone *',
                    hintText: 'e.g. (+95) 9-1234-5678',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email *',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final address = addressCtrl.text.trim();
              final phone = phoneCtrl.text.trim();
              final email = emailCtrl.text.trim();
              if (name.isEmpty ||
                  address.isEmpty ||
                  phone.isEmpty ||
                  email.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please fill in all fields.')),
                );
                return;
              }
              if (!email.contains('@') || !email.contains('.')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid email.')),
                );
                return;
              }
              Navigator.pop(dialogCtx);
              await _saveConfig(
                config.copyWith(
                  agencyName: name,
                  agencyAddress: address,
                  agencyPhone: phone,
                  agencyEmail: email,
                ),
                successMessage: 'Agency contact info updated!',
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAppInfoEditDialog(BuildContext context, HomeConfigModel config) {    final versionCtrl = TextEditingController(text: config.appVersion);
    final devCtrl = TextEditingController(text: config.developedBy);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Edit App Info (Profile Screen)'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: versionCtrl,
                decoration: const InputDecoration(
                  labelText: 'App Version No *',
                  hintText: 'e.g. 1.0.0',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: devCtrl,
                decoration: const InputDecoration(
                  labelText: 'Developed By *',
                  hintText: 'e.g. Naing Paing Oo',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final version = versionCtrl.text.trim();
              final dev = devCtrl.text.trim();
              if (version.isEmpty || dev.isEmpty) return;
              Navigator.pop(dialogCtx);
              await _saveConfig(
                config.copyWith(appVersion: version, developedBy: dev),
                successMessage: 'App info updated!',
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showHeroTitleEditDialog(BuildContext context, HomeConfigModel config) {
    final titleCtrl = TextEditingController(text: config.heroSectionTitle);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Edit Hero Section Heading'),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Section Title *',
              hintText: 'e.g. Featured Destinations',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final title = titleCtrl.text.trim();
              if (title.isEmpty) return;
              Navigator.pop(dialogCtx);
              await _saveConfig(
                config.copyWith(heroSectionTitle: title),
                successMessage: 'Hero section heading updated!',
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showHeroSlideDialog(
    BuildContext context,
    HomeConfigModel config, {
    int? existingIndex,
  }) {
    final isEditing = existingIndex != null;
    final existing = isEditing ? config.heroSlides[existingIndex] : null;

    final tagCtrl = TextEditingController(text: existing?.tag ?? '');
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subtitleCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final imageCtrl = TextEditingController(
      text: existing?.imagePath ?? _bundledSliderAssets.first,
    );

    Uint8List? pickedBytes;
    String? pickedFileName;
    bool isUploading = false;
    String? errorText;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final previewSlide = HeroSlideModel(
            id: existing?.id ?? 'preview',
            imagePath: imageCtrl.text.trim(),
            tag: tagCtrl.text.trim(),
            title: titleCtrl.text.trim(),
            subtitle: subtitleCtrl.text.trim(),
          );

          return AlertDialog(
            title: Text(isEditing ? 'Edit Hero Slide' : 'Add Hero Slide'),
            content: SizedBox(
              width: MediaQuery.of(context).size.width < 500
                  ? double.maxFinite
                  : 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Slide Image Preview
                    Container(
                      height: 155,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.shade900,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: pickedBytes != null
                          ? Image.memory(pickedBytes!, fit: BoxFit.cover)
                          : _buildSlideImage(previewSlide),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: isUploading
                              ? null
                              : () async {
                                  final file = await _picker.pickImage(
                                    source: ImageSource.gallery,
                                    imageQuality: 85,
                                    maxWidth: 1600,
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
                                ? 'Change Uploaded Image'
                                : 'Upload Image to Cloudinary',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        if (pickedFileName != null)
                          Text(
                            pickedFileName!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.green,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Quick pick from built-in slider assets
                    DropdownButtonFormField<String>(
                      initialValue:
                          _bundledSliderAssets.contains(imageCtrl.text.trim())
                          ? imageCtrl.text.trim()
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Or Choose Built-in Slider Asset',
                        isDense: true,
                      ),
                      items: _bundledSliderAssets.map((asset) {
                        final label = asset.split('/').last;
                        return DropdownMenuItem(
                          value: asset,
                          child: Text(
                            label,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: isUploading
                          ? null
                          : (val) {
                              if (val == null) return;
                              setDialogState(() {
                                pickedBytes = null;
                                pickedFileName = null;
                                imageCtrl.text = val;
                              });
                            },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: imageCtrl,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Image URL or Asset Path *',
                        hintText:
                            'https://res.cloudinary.com/... or assets/slider/...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: tagCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tagline Chip *',
                        hintText: 'e.g. Get Away On This Weekend',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Hero Slide Title *',
                        hintText: 'e.g. BAGAN ANCIENT CITY',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: subtitleCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description Subtitle *',
                        hintText:
                            'Explore thousands of sacred pagodas & sunrise balloon vistas',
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
                onPressed: isUploading ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isUploading
                    ? null
                    : () async {
                        final tag = tagCtrl.text.trim();
                        final title = titleCtrl.text.trim();
                        final subtitle = subtitleCtrl.text.trim();
                        var imagePath = imageCtrl.text.trim();

                        if (title.isEmpty || tag.isEmpty || subtitle.isEmpty) {
                          setDialogState(
                            () => errorText =
                                'Please fill in Tagline, Title, and Subtitle.',
                          );
                          return;
                        }
                        if (pickedBytes == null && imagePath.isEmpty) {
                          setDialogState(
                            () => errorText =
                                'Please upload an image or provide an image URL / asset path.',
                          );
                          return;
                        }

                        setDialogState(() {
                          isUploading = true;
                          errorText = null;
                        });

                        try {
                          if (pickedBytes != null) {
                            imagePath = await ref
                                .read(packageRepositoryProvider)
                                .uploadImage(
                                  bytes: pickedBytes!,
                                  originalName:
                                      pickedFileName ?? 'hero_slide.jpg',
                                  bucket:
                                      CloudinaryStorageService.packagesFolder,
                                  prefix: 'hero',
                                );
                          }

                          final newSlide = HeroSlideModel(
                            id:
                                existing?.id ??
                                'slide_${DateTime.now().millisecondsSinceEpoch}',
                            imagePath: imagePath,
                            tag: tag,
                            title: title,
                            subtitle: subtitle,
                          );

                          final slides = List<HeroSlideModel>.from(
                            config.heroSlides,
                          );
                          if (isEditing) {
                            slides[existingIndex] = newSlide;
                          } else {
                            slides.add(newSlide);
                          }

                          await _saveConfig(
                            config.copyWith(heroSlides: slides),
                            successMessage: isEditing
                                ? 'Hero slide updated!'
                                : 'Hero slide added!',
                          );

                          if (dialogCtx.mounted) {
                            Navigator.pop(dialogCtx);
                          }
                        } catch (e) {
                          setDialogState(() {
                            isUploading = false;
                            errorText = 'Save failed: $e';
                          });
                        }
                      },
                child: isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isEditing ? 'Save Slide' : 'Add Slide'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteSlide(
    BuildContext context,
    HomeConfigModel config,
    int index,
  ) {
    final slide = config.heroSlides[index];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Hero Slide?'),
          ],
        ),
        content: Text(
          'Are you sure you want to remove "${slide.title}" from the Home Screen Hero Carousel?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final list = List<HeroSlideModel>.from(config.heroSlides)
                ..removeAt(index);
              await _saveConfig(
                config.copyWith(heroSlides: list),
                successMessage: 'Hero slide deleted.',
              );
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

  void _confirmResetDefaults(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Home Screen Settings?'),
        content: const Text(
          'This will make all Home Screen sections visible and restore the 5 default Hero Carousel slides.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _saveConfig(
                HomeConfigModel.defaults(),
                successMessage: 'Home Screen restored to defaults.',
              );
            },
            child: const Text('Reset Defaults'),
          ),
        ],
      ),
    );
  }
}
