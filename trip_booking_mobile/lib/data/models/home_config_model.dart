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
  final String agencyName;
  final String agencyAddress;
  final String agencyPhone;
  final String agencyEmail;

  /// Global advance payment (deposit) settings. Packages can override the amount.
  final bool advancePaymentEnabled;
  final int advanceAmount;
  final int balanceDueDaysBefore;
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
    required this.agencyName,
    required this.agencyAddress,
    required this.agencyPhone,
    required this.agencyEmail,
    this.advancePaymentEnabled = false,
    this.advanceAmount = 50000,
    this.balanceDueDaysBefore = 7,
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
      appVersion: '1.0.0 (1)',
      developedBy: 'Min Naing Paing Oo',
      agencyName: 'Trip Booking Platform',
      agencyAddress: 'No-135, Malar Myaing 8th St, Hlaing Township, Yangon',
      agencyPhone: '(+95) 9-1234-5678',
      agencyEmail: 'contact@tripbookingplatform.com',
      advancePaymentEnabled: false,
      advanceAmount: 50000,
      balanceDueDaysBefore: 7,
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
    String? agencyName,
    String? agencyAddress,
    String? agencyPhone,
    String? agencyEmail,
    bool? advancePaymentEnabled,
    int? advanceAmount,
    int? balanceDueDaysBefore,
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
      agencyName: agencyName ?? this.agencyName,
      agencyAddress: agencyAddress ?? this.agencyAddress,
      agencyPhone: agencyPhone ?? this.agencyPhone,
      agencyEmail: agencyEmail ?? this.agencyEmail,
      advancePaymentEnabled:
          advancePaymentEnabled ?? this.advancePaymentEnabled,
      advanceAmount: advanceAmount ?? this.advanceAmount,
      balanceDueDaysBefore: balanceDueDaysBefore ?? this.balanceDueDaysBefore,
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

  static int _parsePositiveInt(dynamic value, int fallback) {
    int? parsed;
    if (value is int) parsed = value;
    if (value is num) parsed = value.toInt();
    if (value is String) parsed = int.tryParse(value.trim());
    return (parsed != null && parsed >= 0) ? parsed : fallback;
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

    String pick(List<String> keys, String fallback) {
      for (final k in keys) {
        final v = json[k]?.toString().trim();
        if (v != null && v.isNotEmpty) return v;
      }
      return fallback;
    }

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
      agencyName: pick(['agency_name', 'agencyName'], base.agencyName),
      agencyAddress:
          pick(['agency_address', 'agencyAddress'], base.agencyAddress),
      agencyPhone: pick(['agency_phone', 'agencyPhone'], base.agencyPhone),
      agencyEmail: pick(['agency_email', 'agencyEmail'], base.agencyEmail),
      advancePaymentEnabled: _parseBool(
        json['advance_payment_enabled'] ?? json['advancePaymentEnabled'],
        fallback: base.advancePaymentEnabled,
      ),
      advanceAmount: _parsePositiveInt(
        json['advance_amount'] ?? json['advanceAmount'],
        base.advanceAmount,
      ),
      balanceDueDaysBefore: _parsePositiveInt(
        json['balance_due_days_before'] ?? json['balanceDueDaysBefore'],
        base.balanceDueDaysBefore,
      ),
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
      'agency_name': agencyName,
      'agency_address': agencyAddress,
      'agency_phone': agencyPhone,
      'agency_email': agencyEmail,
      'advance_payment_enabled': advancePaymentEnabled,
      'advance_amount': advanceAmount,
      'balance_due_days_before': balanceDueDaysBefore,
      'hero_slides': heroSlides.map((s) => s.toJson()).toList(),
    };
  }
}
