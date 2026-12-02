import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/models/advertisement_model.dart';
import '../../../data/models/home_config_model.dart';
import '../../../state/providers.dart';
import '../../widgets/package_card.dart';
import '../../../core/theme/app_theme.dart';
import '../catalog/subcategory_screen.dart';
import '../catalog/package_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentHeroIndex = 0;

  @override
  Widget build(BuildContext context) {
    final homeConfig =
        ref.watch(homeConfigProvider).valueOrNull ?? HomeConfigModel.defaults();
    final heroSlides = homeConfig.heroSlides;
    final safeHeroIndex = heroSlides.isEmpty
        ? 0
        : _currentHeroIndex.clamp(0, heroSlides.length - 1);

    final categoriesAsync = ref.watch(categoriesProvider);
    final featuredAsync = ref.watch(featuredPackagesProvider);
    final adsAsync = ref.watch(advertisementsProvider);

    final media = MediaQuery.of(context);
    final isLandscape = media.orientation == Orientation.landscape;
    final screenWidth = media.size.width;
    final screenHeight = media.size.height;
    final isPhoneLandscape = isLandscape && screenHeight < 550;
    final isTabletOrDesktop = screenWidth >= 800;

    final heroHeight = isPhoneLandscape
        ? 160.0
        : (isTabletOrDesktop ? 280.0 : 210.0);
    final heroViewport = isPhoneLandscape
        ? 0.72
        : (isTabletOrDesktop ? 0.70 : 0.92);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trip Booking Platform',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            Text(
              'Discover Myanmar with ease',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.support_agent_outlined,
              color: AppTheme.primary,
            ),
            onPressed: () => _showContactDialog(context),
            tooltip: 'Contact Office',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(homeConfigProvider);
          ref.invalidate(categoriesProvider);
          ref.invalidate(featuredPackagesProvider);
          ref.invalidate(advertisementsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!homeConfig.showWelcomeBanner) const SizedBox(height: 12),

                  // 1. Welcome Slogan Header (Controlled via Admin -> Manage Home Screen)
                  if (homeConfig.showWelcomeBanner)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        isPhoneLandscape ? 8 : 12,
                        16,
                        isPhoneLandscape ? 8 : 12,
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: isPhoneLandscape ? 10 : 14,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.primary.withAlpha(20),
                              AppTheme.primaryLight.withAlpha(35),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.primary.withAlpha(40),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withAlpha(30),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.travel_explore,
                                color: AppTheme.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    homeConfig.welcomeTitle,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primary,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    homeConfig.welcomeSubtitle,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // 2. Hero Destinations Carousel (Controlled via Admin -> Manage Home Screen)
                  if (homeConfig.showHeroSection && heroSlides.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              homeConfig.heroSectionTitle,
                              style: Theme.of(
                                context,
                              ).textTheme.titleLarge?.copyWith(fontSize: 18),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${safeHeroIndex + 1}/${heroSlides.length}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    CarouselSlider(
                      options: CarouselOptions(
                        height: heroHeight,
                        autoPlay: heroSlides.length > 1,
                        enableInfiniteScroll: heroSlides.length > 1,
                        autoPlayInterval: const Duration(seconds: 5),
                        autoPlayAnimationDuration: const Duration(
                          milliseconds: 700,
                        ),
                        enlargeCenterPage: heroSlides.length > 1,
                        viewportFraction: heroViewport,
                        onPageChanged: (index, reason) {
                          setState(() => _currentHeroIndex = index);
                        },
                      ),
                      items: heroSlides.map((slide) {
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(35),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Supports both bundled assets and Cloudinary URLs
                              _buildHeroSlideImage(slide),

                              // Gradient Vignette for Contrast
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withAlpha(50),
                                      Colors.transparent,
                                      Colors.black.withAlpha(200),
                                    ],
                                    stops: const [0.0, 0.4, 1.0],
                                  ),
                                ),
                              ),

                              // Slide Text Information
                              Positioned(
                                bottom: 16,
                                left: 16,
                                right: 16,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (slide.tag.trim().isNotEmpty) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.secondary,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withAlpha(60),
                                              blurRadius: 4,
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          slide.tag,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                    ],

                                    // Destination Title
                                    Text(
                                      slide.title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.6,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black87,
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 2),

                                    // Description Subtitle
                                    Text(
                                      slide.subtitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        height: 1.25,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black87,
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),

                    // Hero Dot Indicators
                    if (heroSlides.length > 1) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: heroSlides.asMap().entries.map((entry) {
                          final isSelected = safeHeroIndex == entry.key;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: isSelected ? 22 : 8,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: isSelected
                                  ? AppTheme.primary
                                  : Colors.grey.shade300,
                            ),
                          );
                        }).toList(),
                      ),
                    ],

                    const SizedBox(height: 20),
                  ],

                  // 3. Categories Section
                  if (homeConfig.showCategoriesSection) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Explore by Category',
                            style: Theme.of(
                              context,
                            ).textTheme.titleLarge?.copyWith(fontSize: 18),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: categoriesAsync.when(
                        data: (categories) => ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (context, sepIndex) =>
                              const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          SubcategoryScreen(category: cat),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(26),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withAlpha(8),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primary.withAlpha(20),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          _getCategoryIcon(cat.name),
                                          size: 16,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        cat.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (error, stack) => const SizedBox.shrink(),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],

                  // 4. Featured Tour Packages Section
                  if (homeConfig.showPopularPackagesSection) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Popular Tour Packages',
                            style: Theme.of(
                              context,
                            ).textTheme.titleLarge?.copyWith(fontSize: 18),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: featuredAsync.when(
                        data: (packages) {
                          if (packages.isEmpty) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 36,
                                horizontal: 20,
                              ),
                              alignment: Alignment.center,
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.star_outline_rounded,
                                    size: 48,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No popular packages featured yet.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final isTabletOrLarger = width >= 500;

                              if (!isTabletOrLarger) {
                                // Mobile phone display: single vertical list
                                return ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: packages.length,
                                  itemBuilder: (context, index) {
                                    final pkg = packages[index];
                                    return PackageCard(
                                      package: pkg,
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => PackageDetailScreen(
                                              package: pkg,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                );
                              }

                              // Tablet and larger displays: multi-column responsive grid
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 420,
                                      mainAxisSpacing: 16,
                                      crossAxisSpacing: 16,
                                      mainAxisExtent: 330,
                                    ),
                                itemCount: packages.length,
                                itemBuilder: (context, index) {
                                  final pkg = packages[index];
                                  return PackageCard(
                                    package: pkg,
                                    margin: EdgeInsets.zero,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              PackageDetailScreen(package: pkg),
                                        ),
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (err, _) =>
                            Center(child: Text('Error loading packages: $err')),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],

                  // 5. Sponsored Advertisements (Controlled via Admin -> Manage Home Screen)
                  if (homeConfig.showSponsorsSection)
                    adsAsync.when(
                      data: (ads) {
                        if (ads.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                'Our Sponsors & Partners',
                                style: Theme.of(
                                  context,
                                ).textTheme.titleLarge?.copyWith(fontSize: 18),
                              ),
                            ),
                            const SizedBox(height: 12),
                            CarouselSlider(
                              options: CarouselOptions(
                                height: isPhoneLandscape ? 96.0 : 124.0,
                                autoPlay: true,
                                enlargeCenterPage: true,
                                viewportFraction: isPhoneLandscape
                                    ? 0.75
                                    : (isTabletOrDesktop ? 0.65 : 0.90),
                                autoPlayInterval: const Duration(seconds: 4),
                              ),
                              items: ads.map((ad) {
                                final imageUrl = ad.pictureUrl;
                                final hasLink = ad.hasLink;
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        AppTheme.primaryDark,
                                        AppTheme.primary,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primary.withAlpha(40),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: hasLink
                                          ? () => _openSponsorLink(context, ad)
                                          : null,
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Wrap(
                                                    spacing: 6,
                                                    runSpacing: 4,
                                                    crossAxisAlignment:
                                                        WrapCrossAlignment
                                                            .center,
                                                    children: [
                                                      Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 8,
                                                              vertical: 2,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: Colors.white
                                                              .withAlpha(45),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                6,
                                                              ),
                                                        ),
                                                        child: const Text(
                                                          'SPONSORED',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 9,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            letterSpacing: 0.4,
                                                          ),
                                                        ),
                                                      ),
                                                      if (hasLink)
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 6,
                                                                vertical: 2,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: Colors.white
                                                                .withAlpha(30),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  6,
                                                                ),
                                                          ),
                                                          child: const Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Text(
                                                                'Visit',
                                                                style: TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 9,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                              ),
                                                              SizedBox(
                                                                width: 3,
                                                              ),
                                                              Icon(
                                                                Icons
                                                                    .open_in_new_rounded,
                                                                size: 10,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    ad.title,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    ad.companyName,
                                                    style: const TextStyle(
                                                      color: Colors.white70,
                                                      fontSize: 11,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Container(
                                                width: isPhoneLandscape
                                                    ? 78
                                                    : 96,
                                                height: double.infinity,
                                                color: Colors.white,
                                                child:
                                                    imageUrl != null &&
                                                        imageUrl.isNotEmpty
                                                    ? Image.network(
                                                        imageUrl,
                                                        fit: BoxFit.cover,
                                                        loadingBuilder:
                                                            (
                                                              context,
                                                              child,
                                                              progress,
                                                            ) {
                                                              if (progress ==
                                                                  null) {
                                                                return child;
                                                              }
                                                              return const Center(
                                                                child: SizedBox(
                                                                  width: 20,
                                                                  height: 20,
                                                                  child: CircularProgressIndicator(
                                                                    strokeWidth:
                                                                        2,
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                        errorBuilder:
                                                            (
                                                              context,
                                                              error,
                                                              stackTrace,
                                                            ) => const Center(
                                                              child: Icon(
                                                                Icons
                                                                    .campaign_outlined,
                                                                size: 32,
                                                                color: AppTheme
                                                                    .primary,
                                                              ),
                                                            ),
                                                      )
                                                    : const Center(
                                                        child: Icon(
                                                          Icons
                                                              .campaign_outlined,
                                                          size: 32,
                                                          color:
                                                              AppTheme.primary,
                                                        ),
                                                      ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 24),
                          ],
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (error, stack) => const SizedBox.shrink(),
                    ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSlideImage(HeroSlideModel slide) {
    Widget fallback() => Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F3057), Color(0xFF00587A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.landscape, size: 64, color: Colors.white54),
      ),
    );

    if (slide.isAssetImage) {
      return Image.asset(
        slide.imagePath,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    }

    final url = slide.resolvedNetworkUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: const Color(0xFF0F3057),
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white70,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => fallback(),
      );
    }

    return fallback();
  }

  Future<void> _openSponsorLink(
    BuildContext context,
    AdvertisementModel ad,
  ) async {
    final uri = ad.resolvedLinkUri;
    if (uri == null) return;
    try {
      var launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open link: $uri')));
      }
    } catch (e) {
      debugPrint('[HomeScreen] Failed to open sponsor link ($uri): $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $uri')),
        );
      }
    }
  }

  IconData _getCategoryIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('family')) return Icons.family_restroom;
    if (lower.contains('hiking')) return Icons.hiking;
    if (lower.contains('beach')) return Icons.beach_access;
    if (lower.contains('event')) return Icons.festival;
    if (lower.contains('island')) return Icons.surfing;
    return Icons.tour;
  }

  void _showContactDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Contact Trip Agency',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Divider(height: 24),
              const ListTile(
                leading: Icon(Icons.location_on, color: AppTheme.primary),
                title: Text('Main Office'),
                subtitle: Text(
                  'No-135, Malar Myaing 8th St, Hlaing Township, Yangon',
                ),
              ),
              const ListTile(
                leading: Icon(Icons.phone, color: AppTheme.primary),
                title: Text('Phone'),
                subtitle: Text('(+95) 9-1234-5678'),
              ),
              const ListTile(
                leading: Icon(Icons.email, color: AppTheme.primary),
                title: Text('Email'),
                subtitle: Text('contact@tripbookingplatform.com'),
              ),
            ],
          ),
        );
      },
    );
  }
}
