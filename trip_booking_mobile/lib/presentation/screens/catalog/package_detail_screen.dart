import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import '../../../data/models/hotel_model.dart';
import '../../../data/models/package_model.dart';
import '../../../data/repositories/package_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../state/providers.dart';
import '../booking/booking_screen.dart';
import '../auth/login_screen.dart';

class PackageDetailScreen extends ConsumerStatefulWidget {
  final PackageModel package;

  const PackageDetailScreen({super.key, required this.package});

  @override
  ConsumerState<PackageDetailScreen> createState() => _PackageDetailScreenState();
}

class _PackageDetailScreenState extends ConsumerState<PackageDetailScreen> {
  int _currentImageIndex = 0;

  void _handleBookNow() {
    final isAuthenticated = ref.read(authNotifierProvider);
    if (!isAuthenticated) {
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Text(context.tr('catalog.detail.login_required')),
          content: Text(
            context.tr('catalog.detail.login_required_msg'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(context.tr('common.cancel')),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(),
                  ),
                );
              },
              child: Text(context.tr('catalog.detail.login_now')),
            ),
          ],
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScreen(package: widget.package),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pkg = widget.package;
    final photos = pkg.allPictures;
    final media = MediaQuery.of(context);
    final size = media.size;
    final isLandscape = media.orientation == Orientation.landscape;
    final screenWidth = size.width;
    final screenHeight = size.height;

    // Use multi-column wide layout for landscape mode or width >= 600px
    final useWideLayout = isLandscape || screenWidth >= 600;

    if (useWideLayout) {
      return _buildWideLayout(
        context,
        pkg,
        photos,
        isLandscape: isLandscape,
        screenWidth: screenWidth,
        screenHeight: screenHeight,
      );
    }
    return _buildMobileLayout(context, pkg, photos);
  }

  // -------------------------------------------------------------
  // DESKTOP & TABLET / LANDSCAPE LAYOUT
  // -------------------------------------------------------------
  Widget _buildWideLayout(
    BuildContext context,
    PackageModel pkg,
    List<String> photos, {
    required bool isLandscape,
    required double screenWidth,
    required double screenHeight,
  }) {
    final categoryName = pkg.resolvedCategoryName ?? context.tr('catalog.detail.tour');
    final isPhoneLandscape = isLandscape && screenHeight < 550;
    final isTabletPortrait = !isLandscape && screenWidth < 950;

    final columnGap = isPhoneLandscape ? 16.0 : (isTabletPortrait ? 20.0 : 32.0);
    final contentPadding = isPhoneLandscape
        ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
        : (isTabletPortrait
            ? const EdgeInsets.symmetric(horizontal: 18, vertical: 20)
            : const EdgeInsets.symmetric(horizontal: 28, vertical: 24));

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: isPhoneLandscape ? 48.0 : kToolbarHeight,
        backgroundColor: context.surfaceColor,
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: context.tr('catalog.detail.back_to_packages'),
        ),
        title: Text(
          pkg.name,
          style: TextStyle(
            color: context.textPrimary,
            fontSize: isPhoneLandscape ? 16 : 18,
            fontWeight: FontWeight.bold,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (pkg.isPopular)
            Container(
              margin: EdgeInsets.symmetric(
                vertical: isPhoneLandscape ? 6 : 10,
                horizontal: isPhoneLandscape ? 10 : 16,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: context.tintBg(Colors.amber),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.tintBorder(Colors.amber)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, size: 13, color: context.tintText(Colors.amber)),
                  const SizedBox(width: 4),
                  Text(
                    context.tr('catalog.detail.popular_tour'),
                    style: TextStyle(
                      color: context.tintText(Colors.amber),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: SingleChildScrollView(
            padding: contentPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Meta Badges & Title (Compact in Phone Landscape)
                if (isPhoneLandscape) ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withAlpha(20),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time, size: 13, color: AppTheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              context.tr('catalog.detail.days', {'days': '${pkg.noOfDays}'}),
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.secondary.withAlpha(25),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.landscape_outlined, size: 13, color: Color(0xFF028A66)),
                            const SizedBox(width: 4),
                            Text(
                              categoryName,
                              style: const TextStyle(
                                color: Color(0xFF028A66),
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          pkg.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time, size: 15, color: AppTheme.primary),
                            const SizedBox(width: 6),
                            Text(
                              context.tr('catalog.detail.days_trip', {'days': '${pkg.noOfDays}'}),
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.secondary.withAlpha(25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.landscape_outlined, size: 15, color: Color(0xFF028A66)),
                            const SizedBox(width: 6),
                            Text(
                              categoryName,
                              style: const TextStyle(
                                color: Color(0xFF028A66),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    pkg.name,
                    style: TextStyle(
                      fontSize: isTabletPortrait ? 24 : 28,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Two-Column Split View: Gallery on Left, Details & Booking on Right
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // LEFT COLUMN: Gallery & Inclusions
                    Expanded(
                      flex: isTabletPortrait ? 6 : 7,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildWideGallery(
                            photos,
                            isPhoneLandscape: isPhoneLandscape,
                            isTabletPortrait: isTabletPortrait,
                          ),
                          SizedBox(height: isPhoneLandscape ? 16 : 28),
                          _buildInclusionsCard(pkg, isCompact: isPhoneLandscape),
                          if (pkg.isFamilyTour) ...[
                            SizedBox(height: isPhoneLandscape ? 14 : 24),
                            _buildFamilyVehicleBanner(isCompact: isPhoneLandscape),
                          ] else ...[
                            _buildExpressBannerIfAvailable(pkg, isCompact: isPhoneLandscape),
                          ],
                          _buildPartnerHotelsSection(pkg, isCompact: isPhoneLandscape),
                          SizedBox(height: isPhoneLandscape ? 14 : 24),
                          _buildTripDetailsCard(pkg, isCompact: isPhoneLandscape),
                        ],
                      ),
                    ),

                    SizedBox(width: columnGap),

                    // RIGHT COLUMN: Pricing & Sticky Booking Card
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildWideBookingCard(
                            pkg,
                            isTablet: isTabletPortrait,
                            isPhoneLandscape: isPhoneLandscape,
                          ),
                          SizedBox(height: isPhoneLandscape ? 14 : 24),
                          _buildAssistanceCard(isCompact: isPhoneLandscape),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isPhoneLandscape ? 24 : 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWideGallery(
    List<String> photos, {
    bool isPhoneLandscape = false,
    bool isTabletPortrait = false,
  }) {
    if (photos.isEmpty) {
      return Container(
        height: isPhoneLandscape ? 180 : (isTabletPortrait ? 280 : 360),
        decoration: BoxDecoration(
          color: Colors.blueGrey.shade800,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Icon(Icons.landscape, size: 72, color: Colors.white54),
        ),
      );
    }

    final safeIndex = _currentImageIndex.clamp(0, photos.length - 1);
    final activePhoto = photos[safeIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main Featured Photo
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(isPhoneLandscape ? 12 : 16),
              child: isPhoneLandscape
                  ? SizedBox(
                      height: 180,
                      width: double.infinity,
                      child: Image.network(
                        activePhoto,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.blueGrey.shade800,
                          child: const Center(
                            child: Icon(Icons.landscape, size: 48, color: Colors.white54),
                          ),
                        ),
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: context.borderColor,
                            child: const Center(
                              child: SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  : AspectRatio(
                      aspectRatio: 16 / 10,
                      child: Image.network(
                        activePhoto,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.blueGrey.shade800,
                          child: const Center(
                            child: Icon(Icons.landscape, size: 72, color: Colors.white54),
                          ),
                        ),
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: context.borderColor,
                            child: const Center(
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),

            // Left / Right Prev-Next Arrows
            if (photos.length > 1) ...[
              Positioned(
                left: 8,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Material(
                    color: Colors.black.withAlpha(140),
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: Icon(Icons.chevron_left, color: Colors.white, size: isPhoneLandscape ? 22 : 28),
                      padding: EdgeInsets.all(isPhoneLandscape ? 4 : 8),
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        setState(() {
                          _currentImageIndex = (_currentImageIndex - 1 + photos.length) % photos.length;
                        });
                      },
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Material(
                    color: Colors.black.withAlpha(140),
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: Icon(Icons.chevron_right, color: Colors.white, size: isPhoneLandscape ? 22 : 28),
                      padding: EdgeInsets.all(isPhoneLandscape ? 4 : 8),
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        setState(() {
                          _currentImageIndex = (_currentImageIndex + 1) % photos.length;
                        });
                      },
                    ),
                  ),
                ),
              ),
            ],

            // Photo Count Badge
            Positioned(
              bottom: isPhoneLandscape ? 8 : 14,
              right: isPhoneLandscape ? 8 : 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(160),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.photo_library, size: isPhoneLandscape ? 12 : 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      '${safeIndex + 1} / ${photos.length}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhoneLandscape ? 11 : 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Thumbnail Strip
        if (photos.length > 1) ...[
          SizedBox(height: isPhoneLandscape ? 8 : 12),
          SizedBox(
            height: isPhoneLandscape ? 48 : 68,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, _) => SizedBox(width: isPhoneLandscape ? 6 : 10),
              itemBuilder: (context, index) {
                final isSelected = index == safeIndex;
                return InkWell(
                  onTap: () => setState(() => _currentImageIndex = index),
                  borderRadius: BorderRadius.circular(isPhoneLandscape ? 6 : 10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: isPhoneLandscape ? 68 : 95,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(isPhoneLandscape ? 6 : 10),
                      border: Border.all(
                        color: isSelected ? AppTheme.primary : context.borderColor,
                        width: isSelected ? 2.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppTheme.primary.withAlpha(50),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(isPhoneLandscape ? 5 : 8),
                      child: Image.network(
                        photos[index],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: context.borderColor,
                          child: const Icon(Icons.landscape, size: 20, color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWideBookingCard(
    PackageModel pkg, {
    bool isTablet = false,
    bool isPhoneLandscape = false,
  }) {
    return Container(
      padding: EdgeInsets.all(isPhoneLandscape ? 14 : (isTablet ? 18 : 24)),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.tintBorder(Colors.blue), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pricing section
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('catalog.detail.price_per_tourist'),
                style: TextStyle(
                  fontSize: isPhoneLandscape ? 11 : 12,
                  fontWeight: FontWeight.w600,
                  color: context.textMuted,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      Formatters.formatCurrency(pkg.price),
                      style: TextStyle(
                        fontSize: isPhoneLandscape ? 22 : 26,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.tr('catalog.detail.per_tourist'),
                      style: TextStyle(
                        fontSize: isPhoneLandscape ? 13 : 14,
                        color: context.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('catalog.detail.taxes_included'),
            style: TextStyle(fontSize: isPhoneLandscape ? 11 : 12, color: context.textMuted),
          ),
          Divider(height: isPhoneLandscape ? 18 : 28),

          // Perks list
          _buildCheckRow(context.tr('catalog.detail.perk_instant')),
          _buildCheckRow(context.tr('catalog.detail.perk_guide')),
          _buildCheckRow(context.tr('catalog.detail.perk_pickup')),
          if (!isPhoneLandscape)
            _buildCheckRow(context.tr('catalog.detail.perk_flexible')),

          SizedBox(height: isPhoneLandscape ? 14 : 24),

          // Primary Book Now Button
          ElevatedButton.icon(
            onPressed: _handleBookNow,
            icon: Icon(Icons.bookmark_add, size: isPhoneLandscape ? 18 : 22),
            label: Text(
              context.tr('catalog.detail.book_this_tour_now'),
              style: TextStyle(fontSize: isPhoneLandscape ? 14 : 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              elevation: 2,
              padding: EdgeInsets.symmetric(vertical: isPhoneLandscape ? 12 : 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckRow(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_rounded, size: 17, color: Color(0xFF028A66)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: context.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssistanceCard({bool isCompact = false}) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 12 : 18),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isCompact ? 8 : 10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.headset_mic_outlined, color: AppTheme.primary, size: isCompact ? 18 : 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('catalog.detail.need_help'),
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: isCompact ? 13 : 14),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr('catalog.detail.help_desc'),
                  style: TextStyle(fontSize: isCompact ? 11 : 12, color: context.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInclusionsCard(PackageModel pkg, {bool isCompact = false}) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 14 : 20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified, size: isCompact ? 18 : 20, color: AppTheme.primary),
              const SizedBox(width: 8),
              Text(
                context.tr('catalog.detail.inclusions_services'),
                style: TextStyle(fontSize: isCompact ? 15 : 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(height: isCompact ? 10 : 14),
          _buildInclusionItem(Icons.badge, context.tr('catalog.detail.incl_guide')),
          _buildInclusionItem(Icons.restaurant, context.tr('catalog.detail.incl_meals')),
          _buildInclusionItem(Icons.hotel, context.tr('catalog.detail.incl_pickup')),
          _buildInclusionItem(
            Icons.airport_shuttle,
            pkg.isFamilyTour
                ? context.tr('catalog.detail.incl_car_full')
                : context.tr('catalog.detail.incl_coach'),
          ),
          _buildInclusionItem(Icons.confirmation_number_outlined, context.tr('catalog.detail.incl_fees_full')),
        ],
      ),
    );
  }

  Widget _buildFamilyVehicleBanner({bool isCompact = false}) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 12 : 16),
      decoration: BoxDecoration(
        color: context.tintBg(Colors.green),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.tintBorder(Colors.green)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF028A66).withAlpha(30),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.directions_car_filled, color: const Color(0xFF028A66), size: isCompact ? 18 : 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('catalog.detail.family_title'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: isCompact ? 13 : 14,
                    color: context.tintText(Colors.green),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr('catalog.detail.family_desc'),
                  style: TextStyle(fontSize: isCompact ? 11 : 12, color: context.tintText(Colors.green), height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripDetailsCard(PackageModel pkg, {bool isCompact = false}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isCompact ? 14 : 20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.map_outlined, size: isCompact ? 18 : 20, color: AppTheme.primary),
              const SizedBox(width: 8),
              Text(
                context.tr('catalog.detail.trip_details_itinerary'),
                style: TextStyle(fontSize: isCompact ? 15 : 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(height: isCompact ? 8 : 12),
          Text(
            pkg.detail.trim().isNotEmpty
                ? pkg.detail
                : context.tr('catalog.detail.default_desc_wide'),
            style: TextStyle(
              fontSize: isCompact ? 13 : 14,
              color: context.textPrimary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // MOBILE LAYOUT (< 700px)
  // -------------------------------------------------------------
  Widget _buildMobileLayout(BuildContext context, PackageModel pkg, List<String> photos) {
    final categoryName = pkg.resolvedCategoryName ?? context.tr('catalog.detail.tour');

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Collapsible Image Header
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.black.withAlpha(120),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: context.tr('common.back'),
                ),
              ),
            ),
            actions: [
              if (pkg.isPopular)
                Container(
                  margin: const EdgeInsets.only(right: 14, top: 10, bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade400,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, size: 14, color: Colors.black87),
                      const SizedBox(width: 4),
                      Text(
                        context.tr('catalog.detail.popular'),
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (photos.isNotEmpty)
                    CarouselSlider(
                      options: CarouselOptions(
                        height: 320,
                        viewportFraction: 1.0,
                        enableInfiniteScroll: photos.length > 1,
                        autoPlay: photos.length > 1,
                        onPageChanged: (index, _) {
                          setState(() => _currentImageIndex = index);
                        },
                      ),
                      items: photos.map((photo) {
                        return Image.network(
                          photo,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.blueGrey.shade800,
                            child: const Center(
                              child: Icon(
                                Icons.landscape,
                                size: 72,
                                color: Colors.white54,
                              ),
                            ),
                          ),
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              color: context.borderColor,
                              child: const Center(
                                child: SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            );
                          },
                        );
                      }).toList(),
                    )
                  else
                    Container(
                      color: AppTheme.primaryDark,
                      child: const Center(
                        child: Icon(Icons.landscape, size: 72, color: Colors.white54),
                      ),
                    ),

                  // Gradient Overlay for readability
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withAlpha(100),
                            Colors.transparent,
                            Colors.black.withAlpha(180),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Image Indicators
                  if (photos.length > 1)
                    Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: photos.asMap().entries.map((entry) {
                          return Container(
                            width: _currentImageIndex == entry.key ? 18 : 8,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: _currentImageIndex == entry.key
                                  ? AppTheme.secondary
                                  : Colors.white.withAlpha(130),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Package Details Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badges: Days & Category
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withAlpha(25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time, size: 14, color: AppTheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              context.tr('catalog.detail.days_trip', {'days': '${pkg.noOfDays}'}),
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.secondary.withAlpha(30),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          categoryName,
                          style: const TextStyle(
                            color: Color(0xFF028A66),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Title
                  Text(
                    pkg.name,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Price Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.tintBg(Colors.blue),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.tintBorder(Colors.blue)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.tr('catalog.detail.price_per_tourist_colon'),
                          style: TextStyle(fontWeight: FontWeight.w600, color: context.textPrimary),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              Formatters.formatCurrency(pkg.price),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (pkg.isFamilyTour) ...[
                    const SizedBox(height: 16),
                    _buildFamilyVehicleBanner(),
                  ] else ...[
                    _buildExpressBannerIfAvailable(pkg),
                  ],

                  _buildPartnerHotelsSection(pkg),

                  const SizedBox(height: 24),

                  // Itinerary & Service Details
                  Text(
                    context.tr('catalog.detail.trip_details_services'),
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Text(
                      pkg.detail.trim().isNotEmpty ? pkg.detail : context.tr('catalog.detail.default_desc_mobile'),
                      style: TextStyle(
                        fontSize: 14,
                        color: context.textMuted,
                        height: 1.6,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // What's Included Card
                  Text(
                    context.tr('catalog.detail.inclusions'),
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  _buildInclusionItem(Icons.badge, context.tr('catalog.detail.incl_guide')),
                  _buildInclusionItem(Icons.restaurant, context.tr('catalog.detail.incl_meals')),
                  _buildInclusionItem(Icons.hotel, context.tr('catalog.detail.incl_pickup')),
                  _buildInclusionItem(
                    Icons.airport_shuttle,
                    pkg.isFamilyTour
                        ? context.tr('catalog.detail.incl_car_short')
                        : context.tr('catalog.detail.incl_coach'),
                  ),
                  _buildInclusionItem(Icons.confirmation_number_outlined, context.tr('catalog.detail.incl_fees_short')),

                  const SizedBox(height: 80), // Padding for sticky bottom button
                ],
              ),
            ),
          ),
        ],
      ),

      // Sticky Bottom Booking Bar
      bottomSheet: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(20),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('catalog.detail.total_from'), style: TextStyle(fontSize: 11, color: context.textMuted)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Formatters.formatCurrency(pkg.price),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              ElevatedButton.icon(
                onPressed: _handleBookNow,
                icon: const Icon(Icons.bookmark_add),
                label: Text(context.tr('catalog.detail.book_now')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpressBannerIfAvailable(
    PackageModel pkg, {
    bool isCompact = false,
  }) {
    final dates =
        ref.watch(tripDatesByPackageProvider(pkg.id)).valueOrNull ?? const [];
    final hasExpress = dates.any((d) => d.hasExpressSeatMap);
    if (!hasExpress) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: isCompact ? 14 : 18),
      child: Container(
        padding: EdgeInsets.all(isCompact ? 12 : 16),
        decoration: BoxDecoration(
          color: context.tintBg(Colors.blue),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.tintBorder(Colors.blue)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primary.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.event_seat_rounded,
                color: AppTheme.primary,
                size: isCompact ? 18 : 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('catalog.detail.express_title'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: isCompact ? 13 : 14,
                      color: context.isDark ? context.textPrimary : AppTheme.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    context.tr('catalog.detail.express_desc'),
                    style: TextStyle(
                      fontSize: isCompact ? 11 : 12,
                      color: context.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartnerHotelsSection(
    PackageModel pkg, {
    bool isCompact = false,
  }) {
    final allHotels = ref.watch(hotelsProvider).valueOrNull ?? const <HotelModel>[];
    final hotels = PackageRepository.filterHotelsForPackage(allHotels, pkg);
    if (hotels.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: isCompact ? 14 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.hotel_outlined,
                size: isCompact ? 18 : 20,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr('catalog.detail.partner_hotels', {'count': '${hotels.length}'}),
                  style: TextStyle(
                    fontSize: isCompact ? 15 : 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('catalog.detail.partner_hotels_hint'),
            style: TextStyle(fontSize: 12, color: context.textMuted),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: hotels.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final h = hotels[idx];
                final img = h.pictureUrl;
                return Container(
                  width: 225,
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 82,
                        height: double.infinity,
                        child: img != null && img.isNotEmpty
                            ? Image.network(
                                img,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  color: context.subtleFill,
                                  child: const Icon(
                                    Icons.hotel_rounded,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              )
                            : Container(
                                color: context.subtleFill,
                                child: const Icon(
                                  Icons.hotel_rounded,
                                  color: AppTheme.primary,
                                ),
                              ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                h.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: List.generate(
                                  h.starRating,
                                  (_) => const Icon(
                                    Icons.star_rounded,
                                    size: 12,
                                    color: Colors.amber,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                h.roomType,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: context.textMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: h.isIncluded
                                      ? context.tintBg(Colors.green)
                                      : AppTheme.primary.withAlpha(20),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  h.isIncluded
                                      ? context.tr('catalog.detail.included')
                                      : context.tr('catalog.detail.per_pax', {'price': Formatters.formatCurrency(h.extraPrice)}),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: h.isIncluded
                                        ? const Color(0xFF028A66)
                                        : AppTheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInclusionItem(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: context.textPrimary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
