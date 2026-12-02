import '../services/cloudinary_storage_service.dart';

class HeroSlideModel {
  final String id;
  final String imagePath;
  final String tag;
  final String title;
  final String subtitle;

  const HeroSlideModel({
    required this.id,
    required this.imagePath,
    required this.tag,
    required this.title,
    required this.subtitle,
  });

  bool get isNetworkImage =>
      imagePath.trim().startsWith('http://') ||
      imagePath.trim().startsWith('https://');

  bool get isAssetImage => imagePath.trim().startsWith('assets/');

  String? get resolvedNetworkUrl {
    if (isAssetImage) return null;
    return CloudinaryStorageService.resolveImageUrl(
      imagePath,
      folder: CloudinaryStorageService.packagesFolder,
    );
  }

  HeroSlideModel copyWith({
    String? id,
    String? imagePath,
    String? tag,
    String? title,
    String? subtitle,
  }) {
    return HeroSlideModel(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      tag: tag ?? this.tag,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
    );
  }

  factory HeroSlideModel.fromJson(Map<String, dynamic> json, {int index = 0}) {
    return HeroSlideModel(
      id: (json['id']?.toString().trim().isNotEmpty == true)
          ? json['id'].toString().trim()
          : 'slide_${index + 1}',
      imagePath: (json['image_path'] ?? json['imagePath'] ?? '')
          .toString()
          .trim(),
      tag: (json['tag'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'image_path': imagePath,
      'tag': tag,
      'title': title,
      'subtitle': subtitle,
    };
  }
}

class HomeConfigModel {
  final bool showWelcomeBanner;
  final String welcomeTitle;
  final String welcomeSubtitle;
  final bool showHeroSection;
  final String heroSectionTitle;
  final bool showCategoriesSection;
  final bool showPopularPackagesSection;
  final bool showSponsorsSection;
  final String appVersion;
  final String developedBy;
  final List<HeroSlideModel> heroSlides;

  const HomeConfigModel({
    required this.showWelcomeBanner,
    required this.welcomeTitle,
    required this.welcomeSubtitle,
    required this.showHeroSection,
    required this.heroSectionTitle,
    required this.showCategoriesSection,
    required this.showPopularPackagesSection,
    required this.showSponsorsSection,
    required this.appVersion,
    required this.developedBy,
    required this.heroSlides,
  });

  static const List<HeroSlideModel> defaultHeroSlides = [
    HeroSlideModel(
      id: 'slide_1',
      imagePath: 'assets/slider/Bagan1.webp',
      tag: 'Get Away On This Weekend',
      title: 'BAGAN ANCIENT CITY',
      subtitle:
          'Explore thousands of sacred pagodas, temples & sunrise balloon vistas',
    ),
    HeroSlideModel(
      id: 'slide_2',
      imagePath: 'assets/slider/UPain.jpg',
      tag: 'Have Fun On The Bridge',
      title: 'U PAIN BRIDGE',
      subtitle:
          "Walk across the world's longest historic teak bridge in Mandalay",
    ),
    HeroSlideModel(
      id: 'slide_3',
      imagePath: 'assets/slider/Island2.jpg',
      tag: 'Relax On This Vacation',
      title: 'SEE IT! FEEL IT! LOVE IT!',
      subtitle:
          'Turquoise ocean waters and pristine virgin islands in Southern Myanmar',
    ),
    HeroSlideModel(
      id: 'slide_4',
      imagePath: 'assets/slider/Inlay1.jpg',
      tag: 'Have Fun On The Lake',
      title: 'INLAY LAKE',
      subtitle:
          'Iconic leg-rowers, floating lotus gardens & serene lakeside stilt villas',
    ),
    HeroSlideModel(
      id: 'slide_5',
      imagePath: 'assets/slider/Kyaikhtiyoe1.jpg',
      tag: 'Wonderful Trip On This Month',
      title: 'KYAIKHTIYOE PAGODA',
      subtitle:
          'The legendary golden rock balancing majestically atop Mount Kyaiktiyo',
    ),
  ];

  static HomeConfigModel defaults() {
    return const HomeConfigModel(
      showWelcomeBanner: true,
      welcomeTitle: 'WELCOME TO OUR PLATFORM',
      welcomeSubtitle: 'We are a leading travel & tour agency across Myanmar',
      showHeroSection: true,
      heroSectionTitle: 'Featured Destinations',
      showCategoriesSection: true,
      showPopularPackagesSection: true,
      showSponsorsSection: true,
      appVersion: '1.0.0',
      developedBy: 'Naing Paing Oo',
      heroSlides: defaultHeroSlides,
    );
  }

  HomeConfigModel copyWith({
    bool? showWelcomeBanner,
    String? welcomeTitle,
    String? welcomeSubtitle,
    bool? showHeroSection,
    String? heroSectionTitle,
    bool? showCategoriesSection,
    bool? showPopularPackagesSection,
    bool? showSponsorsSection,
    String? appVersion,
    String? developedBy,
    List<HeroSlideModel>? heroSlides,
  }) {
    return HomeConfigModel(
      showWelcomeBanner: showWelcomeBanner ?? this.showWelcomeBanner,
      welcomeTitle: welcomeTitle ?? this.welcomeTitle,
      welcomeSubtitle: welcomeSubtitle ?? this.welcomeSubtitle,
      showHeroSection: showHeroSection ?? this.showHeroSection,
      heroSectionTitle: heroSectionTitle ?? this.heroSectionTitle,
      showCategoriesSection:
          showCategoriesSection ?? this.showCategoriesSection,
      showPopularPackagesSection:
          showPopularPackagesSection ?? this.showPopularPackagesSection,
      showSponsorsSection: showSponsorsSection ?? this.showSponsorsSection,
      appVersion: appVersion ?? this.appVersion,
      developedBy: developedBy ?? this.developedBy,
      heroSlides: heroSlides ?? this.heroSlides,
    );
  }

  static bool _parseBool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }

  factory HomeConfigModel.fromJson(Map<String, dynamic>? json) {
    final base = defaults();
    if (json == null || json.isEmpty) return base;

    List<HeroSlideModel> parsedSlides = base.heroSlides;
    final rawSlides = json['hero_slides'] ?? json['heroSlides'];
    if (rawSlides is List) {
      parsedSlides = rawSlides
          .asMap()
          .entries
          .where((e) => e.value is Map)
          .map(
            (e) => HeroSlideModel.fromJson(
              Map<String, dynamic>.from(e.value as Map),
              index: e.key,
            ),
          )
          .toList();
    }

    final rawWelcomeTitle = (json['welcome_title'] ?? json['welcomeTitle'])
        ?.toString()
        .trim();
    final rawWelcomeSubtitle =
        (json['welcome_subtitle'] ?? json['welcomeSubtitle'])
            ?.toString()
            .trim();
    final rawHeroTitle =
        (json['hero_section_title'] ?? json['heroSectionTitle'])
            ?.toString()
            .trim();
    final rawAppVersion = (json['app_version'] ?? json['appVersion'])
        ?.toString()
        .trim();
    final rawDevelopedBy = (json['developed_by'] ?? json['developedBy'])
        ?.toString()
        .trim();

    return HomeConfigModel(
      showWelcomeBanner: _parseBool(
        json['show_welcome_banner'] ?? json['showWelcomeBanner'],
        fallback: base.showWelcomeBanner,
      ),
      welcomeTitle: (rawWelcomeTitle != null && rawWelcomeTitle.isNotEmpty)
          ? rawWelcomeTitle
          : base.welcomeTitle,
      welcomeSubtitle:
          (rawWelcomeSubtitle != null && rawWelcomeSubtitle.isNotEmpty)
          ? rawWelcomeSubtitle
          : base.welcomeSubtitle,
      showHeroSection: _parseBool(
        json['show_hero_section'] ?? json['showHeroSection'],
        fallback: base.showHeroSection,
      ),
      heroSectionTitle: (rawHeroTitle != null && rawHeroTitle.isNotEmpty)
          ? rawHeroTitle
          : base.heroSectionTitle,
      showCategoriesSection: _parseBool(
        json['show_categories_section'] ?? json['showCategoriesSection'],
        fallback: base.showCategoriesSection,
      ),
      showPopularPackagesSection: _parseBool(
        json['show_popular_packages_section'] ??
            json['showPopularPackagesSection'],
        fallback: base.showPopularPackagesSection,
      ),
      showSponsorsSection: _parseBool(
        json['show_sponsors_section'] ?? json['showSponsorsSection'],
        fallback: base.showSponsorsSection,
      ),
      appVersion: (rawAppVersion != null && rawAppVersion.isNotEmpty)
          ? rawAppVersion
          : base.appVersion,
      developedBy: (rawDevelopedBy != null && rawDevelopedBy.isNotEmpty)
          ? rawDevelopedBy
          : base.developedBy,
      heroSlides: parsedSlides,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'show_welcome_banner': showWelcomeBanner,
      'welcome_title': welcomeTitle,
      'welcome_subtitle': welcomeSubtitle,
      'show_hero_section': showHeroSection,
      'hero_section_title': heroSectionTitle,
      'show_categories_section': showCategoriesSection,
      'show_popular_packages_section': showPopularPackagesSection,
      'show_sponsors_section': showSponsorsSection,
      'app_version': appVersion,
      'developed_by': developedBy,
      'hero_slides': heroSlides.map((s) => s.toJson()).toList(),
    };
  }
}
