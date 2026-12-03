import 'package:flutter/foundation.dart';
import '../models/category_model.dart';
import '../models/subcategory_model.dart';
import '../models/package_model.dart';
import '../models/car_price_model.dart';
import '../models/trip_date_model.dart';
import '../models/advertisement_model.dart';
import '../models/home_config_model.dart';
import '../models/hotel_model.dart';
import '../models/vehicle_model.dart';
import '../services/cloudinary_storage_service.dart';
import '../services/firestore_catalog_service.dart';

class PackageRepository {
  final CloudinaryStorageService _storageService = CloudinaryStorageService();
  final FirestoreCatalogService _firestoreService = FirestoreCatalogService();

  /// 1. Fetch Categories strictly from Cloud Firestore (offline local fallback only)
  Future<List<CategoryModel>> getCategories() async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getCategories();
        if (list.isNotEmpty) {
          debugPrint('[PackageRepository] Fetched ${list.length} categories from Firestore');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getCategories Firestore error: $e');
      }
    }

    return _getCategoriesLocalFallback();
  }

  /// 1b. Stream Categories live from Cloud Firestore for the Home Screen
  Stream<List<CategoryModel>> watchCategories() async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final list in _firestoreService.watchCategories()) {
          if (list.isNotEmpty) {
            debugPrint('[PackageRepository] Streamed ${list.length} categories from Firestore');
            yield list;
            continue;
          }
          yield _getCategoriesLocalFallback();
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchCategories Firestore error: $e');
      }
    }

    yield _getCategoriesLocalFallback();
  }

  List<CategoryModel> _getCategoriesLocalFallback() {
    final fallback = List<CategoryModel>.from(_fallbackCategories);
    fallback.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return fallback;
  }

  /// 2. Fetch Subcategories by Category strictly from Cloud Firestore (offline local fallback only)
  Future<List<SubcategoryModel>> getSubcategories(int categoryId) async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getSubcategories(categoryId);
        if (list != null) {
          debugPrint('[PackageRepository] Fetched ${list.length} subcategories for category $categoryId from Firestore');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getSubcategories Firestore error: $e');
      }
    }

    return _getSubcategoriesLocalFallback(categoryId);
  }

  /// 2b. Stream Subcategories by Category live from Cloud Firestore
  Stream<List<SubcategoryModel>> watchSubcategories(int categoryId) async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        bool? hasSeededSubcategories;
        await for (final list in _firestoreService.watchSubcategories(categoryId)) {
          if (list.isNotEmpty) {
            hasSeededSubcategories = true;
            debugPrint('[PackageRepository] Streamed ${list.length} subcategories for category $categoryId from Firestore');
            yield list;
            continue;
          }
          hasSeededSubcategories ??= await _firestoreService.hasAnySubcategories();
          if (hasSeededSubcategories) {
            yield const [];
          } else {
            yield _getSubcategoriesLocalFallback(categoryId);
          }
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchSubcategories Firestore error: $e');
      }
    }

    yield _getSubcategoriesLocalFallback(categoryId);
  }

  List<SubcategoryModel> _getSubcategoriesLocalFallback(int categoryId) {
    final fallback = _fallbackSubcategories
        .where((s) => s.categoryId == categoryId)
        .toList();
    fallback.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return fallback;
  }

  /// 3. Fetch Packages by Subcategory strictly from Cloud Firestore (offline local fallback only)
  Future<List<PackageModel>> getPackagesBySubcategory(int subcategoryId) async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getPackagesBySubcategory(subcategoryId);
        if (list != null) {
          debugPrint('[PackageRepository] Fetched ${list.length} packages for subcategory $subcategoryId from Firestore');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getPackagesBySubcategory Firestore error: $e');
      }
    }

    return _fallbackPackages
        .where((p) => p.subcategoryId == subcategoryId)
        .toList();
  }

  /// 3b. Stream Packages by Subcategory live from Cloud Firestore
  Stream<List<PackageModel>> watchPackagesBySubcategory(int subcategoryId) async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final allPackages in _firestoreService.watchAllPackages()) {
          if (allPackages.isEmpty) {
            yield _fallbackPackages
                .where((p) => p.subcategoryId == subcategoryId)
                .toList();
            continue;
          }
          final filtered = allPackages
              .where((p) => p.subcategoryId == subcategoryId)
              .toList();
          debugPrint('[PackageRepository] Streamed ${filtered.length} packages for subcategory $subcategoryId from Firestore');
          yield filtered;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchPackagesBySubcategory Firestore error: $e');
      }
    }

    yield _fallbackPackages
        .where((p) => p.subcategoryId == subcategoryId)
        .toList();
  }

  /// 3c. Fetch all packages in a category strictly from Cloud Firestore (offline local fallback only)
  Future<List<PackageModel>> getPackagesByCategory(int categoryId) async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getPackagesByCategory(categoryId);
        if (list != null) {
          debugPrint('[PackageRepository] Fetched ${list.length} packages for category $categoryId from Firestore');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getPackagesByCategory Firestore error: $e');
      }
    }

    return _fallbackPackages
        .where((p) => p.categoryId == categoryId)
        .toList();
  }

  /// 3d. Stream all packages in a category live from Cloud Firestore
  Stream<List<PackageModel>> watchPackagesByCategory(int categoryId) async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final allPackages in _firestoreService.watchAllPackages()) {
          if (allPackages.isEmpty) {
            yield _fallbackPackages
                .where((p) => p.categoryId == categoryId)
                .toList();
            continue;
          }
          final filtered = allPackages
              .where((p) => p.categoryId == categoryId)
              .toList();
          debugPrint('[PackageRepository] Streamed ${filtered.length} packages for category $categoryId from Firestore');
          yield filtered;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchPackagesByCategory Firestore error: $e');
      }
    }

    yield _fallbackPackages
        .where((p) => p.categoryId == categoryId)
        .toList();
  }

  /// 4. Fetch Featured / Popular Packages strictly from Cloud Firestore (Tourist Home Screen)
  Future<List<PackageModel>> getFeaturedPackages() async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getPopularPackages();
        if (list != null) {
          debugPrint('[PackageRepository] Fetched ${list.length} popular packages from Firestore');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getFeaturedPackages Firestore error: $e');
      }
    }

    return _getFeaturedPackagesLocalFallback();
  }

  /// 4a. Stream Popular Tour Packages live from Cloud Firestore for the Home Screen
  Stream<List<PackageModel>> watchFeaturedPackages() async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final allPackages in _firestoreService.watchAllPackages()) {
          if (allPackages.isEmpty) {
            yield _getFeaturedPackagesLocalFallback();
            continue;
          }
          final popular = allPackages.where((p) => p.isPopular).toList()
            ..sort((a, b) => b.id.compareTo(a.id));
          debugPrint(
            '[PackageRepository] Streamed ${popular.length} popular packages (of ${allPackages.length}) from Firestore',
          );
          yield popular;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchFeaturedPackages Firestore error: $e');
      }
    }

    yield _getFeaturedPackagesLocalFallback();
  }

  List<PackageModel> _getFeaturedPackagesLocalFallback() {
    return _fallbackPackages.where((p) => p.isPopular).toList();
  }

  /// 4b. Fetch All Packages from Cloud Firestore (for Admin Management)
  Future<List<PackageModel>> getAllPackages() async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getAllPackages();
        if (list.isNotEmpty) {
          debugPrint('[PackageRepository] Fetched ${list.length} packages from Firestore');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getAllPackages Firestore error: $e');
      }
    }

    return _fallbackPackages;
  }

  /// 4c. Toggle Popular Package Status in Cloud Firestore
  Future<bool> togglePackagePopular(int packageId, bool isPopular) async {
    PackageModel? updatedPkg;

    final index = _fallbackPackages.indexWhere((p) => p.id == packageId);
    if (index != -1) {
      _fallbackPackages[index] =
          _fallbackPackages[index].copyWith(isPopular: isPopular);
      updatedPkg = _fallbackPackages[index];
    }

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.setPackagePopular(
        packageId,
        isPopular,
        packageData: updatedPkg,
      );
      return true;
    }

    return index != -1;
  }

  /// 5. Fetch Car Prices for Family Tour Package from Cloud Firestore
  Future<CarPriceModel?> getCarPrice(int packageId) async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final carPrice = await _firestoreService.getCarPrice(packageId);
        if (carPrice != null) return carPrice;
      } catch (e) {
        debugPrint('[PackageRepository] getCarPrice Firestore error: $e');
      }
    }

    return _fallbackCarPrices.cast<CarPriceModel?>().firstWhere(
          (c) => c?.packageId == packageId,
          orElse: () => null,
        );
  }

  Future<CarPriceModel?> getCarPriceByPackage(int packageId) => getCarPrice(packageId);

  /// 6. Fetch Scheduled Trip Dates for Regular Tour Package from Cloud Firestore
  Future<List<TripDateModel>> getTripDates(int packageId) async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final dates = await _firestoreService.getTripDates(packageId);
        if (dates != null && dates.isNotEmpty) {
          return dates;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getTripDates Firestore error: $e');
      }
    }

    final dates = _fallbackTripDates.where((d) => d.packageId == packageId).toList();
    if (dates.isEmpty) {
      // Default future dates if none explicitly configured
      final now = DateTime.now();
      return [
        TripDateModel(id: 1, packageId: packageId, departureDate: _formatDate(now.add(const Duration(days: 7)))),
        TripDateModel(id: 2, packageId: packageId, departureDate: _formatDate(now.add(const Duration(days: 14)))),
        TripDateModel(id: 3, packageId: packageId, departureDate: _formatDate(now.add(const Duration(days: 21)))),
      ];
    }
    return dates;
  }

  Future<List<TripDateModel>> getTripDatesByPackage(int packageId) => getTripDates(packageId);

  /// 7. Fetch Advertisements / Sponsors strictly from Cloud Firestore (offline local fallback only)
  Future<List<AdvertisementModel>> getAdvertisements() async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getAdvertisements();
        if (list.isNotEmpty) {
          debugPrint('[PackageRepository] Fetched ${list.length} sponsors from Firestore');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getAdvertisements Firestore error: $e');
      }
    }

    return _fallbackAds;
  }

  /// 7b. Stream Advertisements / Sponsors live from Cloud Firestore for the Home Screen
  Stream<List<AdvertisementModel>> watchAdvertisements() async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final list in _firestoreService.watchAdvertisements()) {
          if (list.isNotEmpty) {
            debugPrint('[PackageRepository] Streamed ${list.length} sponsors from Firestore');
            yield list;
            continue;
          }
          yield _fallbackAds;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchAdvertisements Firestore error: $e');
      }
    }

    yield _fallbackAds;
  }

  static String _formatDate(DateTime dt) =>
      "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";

  // ==========================================
  // Fallback Local Data (from trip.sql)
  // ==========================================
  static final List<CategoryModel> _fallbackCategories = [
    CategoryModel(id: 1, name: 'Family Tours'),
    CategoryModel(id: 2, name: 'Hiking Tours'),
    CategoryModel(id: 3, name: 'Beach Relax Tours'),
    CategoryModel(id: 4, name: 'Special Event Tours'),
    CategoryModel(id: 5, name: 'Island Tours'),
  ];

  static final List<SubcategoryModel> _fallbackSubcategories = [
    SubcategoryModel(id: 11, name: 'Family Tours in Kachin State', categoryId: 1, detail: 'Kachin State'),
    SubcategoryModel(id: 12, name: 'Family Tours in Mon State', categoryId: 1, detail: 'Mon State'),
    SubcategoryModel(id: 13, name: 'Family Tours in Kayin State', categoryId: 1, detail: 'Kayin State'),
    SubcategoryModel(id: 14, name: 'Family Tours in Mandalay Region', categoryId: 1, detail: 'Mandalay Region'),
    SubcategoryModel(id: 15, name: 'Family Tours in Sagaing Region', categoryId: 1, detail: 'Sagaing Region'),
    SubcategoryModel(id: 16, name: 'Hiking Tours in Kayin State', categoryId: 2, detail: 'Kayin State'),
    SubcategoryModel(id: 17, name: 'Hiking Tours in Mon State', categoryId: 2, detail: 'Mon State'),
    SubcategoryModel(id: 18, name: 'Special Event Tours in Shan State', categoryId: 4, detail: 'Shan State'),
    SubcategoryModel(id: 19, name: 'Special Event Tours in Mandalay', categoryId: 4, detail: 'Mandalay Region'),
    SubcategoryModel(id: 21, name: 'Beach Tours in Ayeyarwady', categoryId: 3, detail: 'Ayeyarwady Region'),
    SubcategoryModel(id: 22, name: 'Beach Tours in Rakhine State', categoryId: 3, detail: 'Rakhine State'),
    SubcategoryModel(id: 25, name: 'Island Tours in Tanintharyi', categoryId: 5, detail: 'Tanintharyi Region'),
  ];

  static final List<PackageModel> _fallbackPackages = [
    PackageModel(
      id: 14,
      name: 'Bagan & Mount Popa Explorer',
      categoryId: 1,
      subcategoryId: 14,
      price: 300000,
      picture1: 'popa.jpg',
      picture2: 'Bagan2.jpg',
      detail: '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Selected vehicle, Hotel pick up and drop off, boat fee. Visiting: Dhammayangyi Temple, Shwezigon Pagoda, Ananda Temple, Mount Popa.',
      noOfDays: 4,
      categoryName: 'Family Tours',
      isPopular: true,
    ),
    PackageModel(
      id: 13,
      name: 'Rolling in Hpa-An Nature Tour',
      categoryId: 1,
      subcategoryId: 13,
      price: 200000,
      picture1: 'AMAZING-CAVE-600-x-400.jpg',
      picture2: 'bayin_nyi_cave.jpg',
      detail: '2 Nights & 3 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Selected private car, Hotel pickup. Visiting: Bayin Nyi Cave, Yathae Pyan Cave, Kyauk Kalap, Sadan Cave.',
      noOfDays: 3,
      categoryName: 'Family Tours',
      isPopular: true,
    ),
    PackageModel(
      id: 17,
      name: 'National Kandawgyi Gardens Flower Festival',
      categoryId: 4,
      subcategoryId: 19,
      price: 300000,
      picture1: 'Pyin Oo Lwin flower festival.jpg',
      detail: '2 Nights & 3 Days Trip. VIP Air-conditioned Express, Hotel pick up and drop off, food & drink. Visiting: Chinese Temple, Kandawgyi Botanical Garden, Pwe Kauk Waterfall.',
      noOfDays: 3,
      categoryName: 'Special Event Tours',
    ),
    PackageModel(
      id: 25,
      name: 'Ngwe Saung White Beach Relax',
      categoryId: 3,
      subcategoryId: 21,
      price: 100000,
      picture1: 'ngwe saung2.jpg',
      picture2: 'ngwe-saung-beach.jpg',
      detail: '1 Night & 2 Days Trip. VIP Air-conditioned Express, Hotel pick up and drop off, Breakfast & Lunch Set, Beachfront accommodation.',
      noOfDays: 2,
      categoryName: 'Beach Relax Tours',
      isPopular: true,
    ),
    PackageModel(
      id: 29,
      name: 'Untouched Islands in Myeik Archipelago',
      categoryId: 5,
      subcategoryId: 25,
      price: 1500000,
      picture1: 'Island.jpg',
      picture2: 'myeik-islands.jpg',
      detail: '3 Nights & 4 Days Island Adventure. Domestic Flight tickets, Speedboat transfers, Snorkeling equipment, Island 115, Bo Cho Island, Cock’s Comb Island.',
      noOfDays: 4,
      categoryName: 'Island Tours',
      isPopular: true,
    ),
    PackageModel(
      id: 31,
      name: 'Mount Zwegabin Hiking Trek',
      categoryId: 2,
      subcategoryId: 16,
      price: 100000,
      picture1: 'zwegabin-mountain-8.jpg',
      detail: '2 Nights & 3 Days Mountain Hiking. Local guide, Mountain summit monastery sunrise, VIP Express coach transfer.',
      noOfDays: 3,
      categoryName: 'Hiking Tours',
    ),
  ];

  static final List<CarPriceModel> _fallbackCarPrices = [
    CarPriceModel(id: 1, packageId: 13, car1Price: 350000, car2Price: 700000, car3Price: 1500000),
    CarPriceModel(id: 3, packageId: 14, car1Price: 600000, car2Price: 1500000, car3Price: 2500000),
  ];

  static final List<TripDateModel> _fallbackTripDates = [
    TripDateModel(id: 21, packageId: 25, departureDate: '2024-11-15'),
    TripDateModel(id: 22, packageId: 25, departureDate: '2024-11-22'),
    TripDateModel(id: 33, packageId: 29, departureDate: '2024-12-05'),
    TripDateModel(id: 10, packageId: 31, departureDate: '2024-11-18'),
  ];

  static final List<AdvertisementModel> _fallbackAds = [
    AdvertisementModel(id: 11, title: 'Coca-Cola Products', companyName: 'Coca-Cola Company', picture: 'cocacola upd.jpg'),
    AdvertisementModel(id: 12, title: 'Alexandre Christie Watches', companyName: 'Alexandre Christie', picture: 'ac watch upd.jpg'),
    AdvertisementModel(id: 15, title: 'Royal-D Energy Drink', companyName: 'Royal-D', picture: 'Royal D upd.png'),
  ];

  // ==========================================
  // Admin CRUD Methods
  // ==========================================

  /// Fetch all subcategories across all categories from Cloud Firestore (Ordered A-Z by name)
  Future<List<SubcategoryModel>> getAllSubcategories() async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getAllSubcategories();
        if (list.isNotEmpty) {
          debugPrint('[PackageRepository] Fetched ${list.length} subcategories from Firestore');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getAllSubcategories Firestore error: $e');
      }
    }
    final fallback = List<SubcategoryModel>.from(_fallbackSubcategories);
    fallback.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return fallback;
  }

  /// Package: Create in Cloud Firestore
  Future<PackageModel> createPackage(PackageModel package) async {
    final nextId = package.id > 0
        ? package.id
        : await _firestoreService.nextId(
            FirestoreCatalogService.packagesCollection,
          );
    final created = PackageModel(
      id: nextId,
      name: package.name,
      categoryId: package.categoryId,
      subcategoryId: package.subcategoryId,
      price: package.price,
      picture1: package.picture1,
      picture2: package.picture2,
      picture3: package.picture3,
      detail: package.detail,
      noOfDays: package.noOfDays,
      categoryName: package.categoryName,
      isPopular: package.isPopular,
      hotelIds: package.hotelIds,
      defaultHotelId: package.defaultHotelId,
      defaultVehicleId: package.defaultVehicleId,
    );

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertPackage(created);
    }

    _fallbackPackages.removeWhere((p) => p.id == created.id);
    _fallbackPackages.add(created);
    return created;
  }

  /// Package: Update in Cloud Firestore
  Future<bool> updatePackage(PackageModel package) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertPackage(package);
    }

    final index = _fallbackPackages.indexWhere((p) => p.id == package.id);
    if (index != -1) {
      _fallbackPackages[index] = package;
    }
    return index != -1 || FirestoreCatalogService.isAvailable;
  }

  /// Package: Delete from Cloud Firestore
  Future<bool> deletePackage(int packageId) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.deletePackage(packageId);
    }
    _fallbackPackages.removeWhere((p) => p.id == packageId);
    return true;
  }

  /// Category: Create in Cloud Firestore
  Future<CategoryModel> createCategory(String name) async {
    final nextId = await _firestoreService.nextId(
      FirestoreCatalogService.categoriesCollection,
    );
    final newCat = CategoryModel(id: nextId, name: name);

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertCategory(newCat);
    }

    _fallbackCategories.removeWhere((c) => c.id == newCat.id);
    _fallbackCategories.add(newCat);
    return newCat;
  }

  /// Category: Update in Cloud Firestore
  Future<bool> updateCategory(int id, String name) async {
    final updatedCat = CategoryModel(id: id, name: name);

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertCategory(updatedCat);
    }

    final index = _fallbackCategories.indexWhere((c) => c.id == id);
    if (index != -1) {
      _fallbackCategories[index] = updatedCat;
    }
    return index != -1 || FirestoreCatalogService.isAvailable;
  }

  /// Category: Delete from Cloud Firestore
  Future<bool> deleteCategory(int id) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.deleteCategory(id);
    }
    _fallbackCategories.removeWhere((c) => c.id == id);
    return true;
  }

  /// Subcategory: Create in Cloud Firestore
  Future<SubcategoryModel> createSubcategory(SubcategoryModel subcat) async {
    final nextId = subcat.id > 0
        ? subcat.id
        : await _firestoreService.nextId(
            FirestoreCatalogService.subcategoriesCollection,
          );
    final created = SubcategoryModel(
      id: nextId,
      name: subcat.name,
      categoryId: subcat.categoryId,
      picture: subcat.picture,
      detail: subcat.detail,
    );

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertSubcategory(created);
    }

    _fallbackSubcategories.removeWhere((s) => s.id == created.id);
    _fallbackSubcategories.add(created);
    return created;
  }

  /// Subcategory: Update in Cloud Firestore
  Future<bool> updateSubcategory(SubcategoryModel subcat) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertSubcategory(subcat);
    }

    final index = _fallbackSubcategories.indexWhere((s) => s.id == subcat.id);
    if (index != -1) {
      _fallbackSubcategories[index] = subcat;
    }
    return index != -1 || FirestoreCatalogService.isAvailable;
  }

  /// Subcategory: Delete from Cloud Firestore
  Future<bool> deleteSubcategory(int id) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.deleteSubcategory(id);
    }
    _fallbackSubcategories.removeWhere((s) => s.id == id);
    return true;
  }

  /// Car Price: Save (Insert or Update in Cloud Firestore)
  Future<bool> saveCarPrice(CarPriceModel carPrice) async {
    CarPriceModel savedModel = carPrice;
    if (savedModel.id <= 0) {
      final existing = FirestoreCatalogService.isAvailable
          ? await _firestoreService.getCarPrice(carPrice.packageId)
          : null;
      final resolvedId = existing != null
          ? existing.id
          : await _firestoreService.nextId(
              FirestoreCatalogService.carPricesCollection,
            );
      savedModel = CarPriceModel(
        id: resolvedId,
        packageId: carPrice.packageId,
        car1Price: carPrice.car1Price,
        car2Price: carPrice.car2Price,
        car3Price: carPrice.car3Price,
      );
    }

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertCarPrice(savedModel);
    }

    final index =
        _fallbackCarPrices.indexWhere((c) => c.packageId == savedModel.packageId);
    if (index != -1) {
      _fallbackCarPrices[index] = savedModel;
    } else {
      _fallbackCarPrices.add(savedModel);
    }
    return true;
  }

  /// Trip Date: Create in Cloud Firestore (optionally linked to an Express Vehicle)
  Future<TripDateModel> createTripDate(
    int packageId,
    String departureDate, {
    VehicleModel? vehicle,
  }) async {
    final nextId = await _firestoreService.nextId(
      FirestoreCatalogService.tripDatesCollection,
    );
    final created = TripDateModel(
      id: nextId,
      packageId: packageId,
      departureDate: departureDate,
      vehicleId: vehicle?.id,
      vehicleName: vehicle?.name,
      seatLayout: vehicle?.supportsSeatSelection == true
          ? vehicle!.seatLayout
          : null,
      seatRows: vehicle?.supportsSeatSelection == true
          ? vehicle!.seatRows
          : null,
      hasBackRowBench: vehicle?.supportsSeatSelection == true
          ? vehicle!.hasBackRowBench
          : false,
      seatCapacity: vehicle?.computedSeatCapacity,
      blockedSeats: vehicle?.supportsSeatSelection == true
          ? List<String>.from(vehicle!.blockedSeats)
          : const [],
    );

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertTripDate(created);
    }

    _fallbackTripDates.removeWhere((d) => d.id == created.id);
    _fallbackTripDates.add(created);
    return created;
  }

  /// Trip Date: Assign or change Express Vehicle on an existing scheduled departure
  Future<TripDateModel> updateTripDateVehicle(
    TripDateModel tripDate,
    VehicleModel? vehicle,
  ) async {
    final updated = vehicle == null
        ? tripDate.copyWith(clearVehicle: true)
        : tripDate.copyWith(
            vehicleId: vehicle.id,
            vehicleName: vehicle.name,
            seatLayout:
                vehicle.supportsSeatSelection ? vehicle.seatLayout : null,
            seatRows: vehicle.supportsSeatSelection ? vehicle.seatRows : null,
            hasBackRowBench: vehicle.supportsSeatSelection
                ? vehicle.hasBackRowBench
                : false,
            seatCapacity: vehicle.computedSeatCapacity,
            blockedSeats: tripDate.blockedSeats.isNotEmpty
                ? tripDate.blockedSeats
                : List<String>.from(vehicle.blockedSeats),
          );

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertTripDate(updated);
    }

    final idx = _fallbackTripDates.indexWhere((d) => d.id == updated.id);
    if (idx != -1) {
      _fallbackTripDates[idx] = updated;
    }
    return updated;
  }

  /// Trip Date: Live stream of scheduled dates for [packageId]
  Stream<List<TripDateModel>> watchTripDates(int packageId) async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final list in _firestoreService.watchTripDates(packageId)) {
          yield list;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchTripDates Firestore error: $e');
      }
    }
    yield await getTripDates(packageId);
  }

  /// Trip Date: Live stream of a single scheduled date (real-time seat availability)
  Stream<TripDateModel?> watchTripDate(int tripDateId) async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final date in _firestoreService.watchTripDate(tripDateId)) {
          yield date;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchTripDate Firestore error: $e');
      }
    }
    final match = _fallbackTripDates
        .cast<TripDateModel?>()
        .firstWhere((d) => d?.id == tripDateId, orElse: () => null);
    yield match;
  }

  /// Trip Date: Admin toggle guide/maintenance blocked seat
  Future<void> toggleTripDateBlockedSeat({
    required int tripDateId,
    required String seatCode,
    required bool blocked,
  }) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.toggleTripDateBlockedSeat(
        tripDateId: tripDateId,
        seatCode: seatCode,
        blocked: blocked,
      );
    }
  }

  /// Trip Date: Delete from Cloud Firestore
  Future<bool> deleteTripDate(int id) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.deleteTripDate(id);
    }
    _fallbackTripDates.removeWhere((d) => d.id == id);
    return true;
  }

  // ==========================================
  // Vehicles Master Fleet CRUD
  // ==========================================
  static final List<VehicleModel> _fallbackVehicles =
      List<VehicleModel>.from(VehicleModel.defaultFleet());

  Future<List<VehicleModel>> getVehicles() async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getVehicles();
        return list;
      } catch (e) {
        debugPrint('[PackageRepository] getVehicles Firestore error: $e');
      }
    }
    return List.from(_fallbackVehicles);
  }

  Stream<List<VehicleModel>> watchVehicles() async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final list in _firestoreService.watchVehicles()) {
          yield list;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchVehicles Firestore error: $e');
      }
    }
    yield List.from(_fallbackVehicles);
  }

  Future<VehicleModel> createVehicle(VehicleModel vehicle) async {
    final nextId = vehicle.id > 0
        ? vehicle.id
        : await _firestoreService.nextId(
            FirestoreCatalogService.vehiclesCollection,
          );
    final created = vehicle.copyWith(id: nextId);
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertVehicle(created);
    }
    _fallbackVehicles.removeWhere((v) => v.id == created.id);
    _fallbackVehicles.add(created);
    return created;
  }

  Future<bool> updateVehicle(VehicleModel vehicle) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertVehicle(vehicle);
    }
    final idx = _fallbackVehicles.indexWhere((v) => v.id == vehicle.id);
    if (idx != -1) {
      _fallbackVehicles[idx] = vehicle;
    }
    return true;
  }

  Future<bool> deleteVehicle(int id) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.deleteVehicle(id);
    }
    _fallbackVehicles.removeWhere((v) => v.id == id);
    return true;
  }

  Future<void> seedDefaultVehicles() async {
    for (final v in VehicleModel.defaultFleet()) {
      if (FirestoreCatalogService.isAvailable) {
        await _firestoreService.upsertVehicle(v);
      }
    }
  }

  // ==========================================
  // Partner Hotels Directory CRUD
  // ==========================================
  static final List<HotelModel> _fallbackHotels = [];

  Future<List<HotelModel>> getHotels() async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final list = await _firestoreService.getHotels();
        return list;
      } catch (e) {
        debugPrint('[PackageRepository] getHotels Firestore error: $e');
      }
    }
    return List.from(_fallbackHotels);
  }

  Stream<List<HotelModel>> watchHotels() async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final list in _firestoreService.watchHotels()) {
          yield list;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchHotels Firestore error: $e');
      }
    }
    yield List.from(_fallbackHotels);
  }

  /// Resolves active partner hotels selectable for [package]:
  /// - If `package.hotelIds` is non-empty, returns matching active hotels (default hotel first).
  /// - Otherwise falls back to active hotels tagged with `package.subcategoryId`.
  Future<List<HotelModel>> getHotelsForPackage(PackageModel package) async {
    final all = await getHotels();
    return filterHotelsForPackage(all, package);
  }

  static List<HotelModel> filterHotelsForPackage(
    List<HotelModel> allHotels,
    PackageModel package,
  ) {
    final active = allHotels.where((h) => h.isActive).toList();
    List<HotelModel> matched;
    if (package.hotelIds.isNotEmpty) {
      final allowed = package.hotelIds.toSet();
      matched = active.where((h) => allowed.contains(h.id)).toList();
    } else {
      matched = active
          .where((h) => h.subcategoryId != null && h.subcategoryId == package.subcategoryId)
          .toList();
    }

    matched.sort((a, b) {
      if (package.defaultHotelId != null) {
        if (a.id == package.defaultHotelId && b.id != package.defaultHotelId) {
          return -1;
        }
        if (b.id == package.defaultHotelId && a.id != package.defaultHotelId) {
          return 1;
        }
      }
      final priceCmp = a.extraPrice.compareTo(b.extraPrice);
      if (priceCmp != 0) return priceCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return matched;
  }

  Future<HotelModel> createHotel(HotelModel hotel) async {
    final nextId = hotel.id > 0
        ? hotel.id
        : await _firestoreService.nextId(
            FirestoreCatalogService.hotelsCollection,
          );
    final created = hotel.copyWith(id: nextId);
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertHotel(created);
    }
    _fallbackHotels.removeWhere((h) => h.id == created.id);
    _fallbackHotels.add(created);
    return created;
  }

  Future<bool> updateHotel(HotelModel hotel) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertHotel(hotel);
    }
    final idx = _fallbackHotels.indexWhere((h) => h.id == hotel.id);
    if (idx != -1) {
      _fallbackHotels[idx] = hotel;
    }
    return true;
  }

  Future<bool> deleteHotel(int id) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.deleteHotel(id);
    }
    _fallbackHotels.removeWhere((h) => h.id == id);
    return true;
  }

  /// Advertisement: Create in Cloud Firestore
  Future<bool> createAdvertisement(
    String title,
    String companyName,
    String picture, {
    String? linkUrl,
  }) async {
    final nextId = await _firestoreService.nextId(
      FirestoreCatalogService.advertisementsCollection,
    );
    final normalizedLink = linkUrl?.trim();
    final created = AdvertisementModel(
      id: nextId,
      title: title,
      companyName: companyName,
      picture: picture,
      linkUrl: (normalizedLink != null && normalizedLink.isNotEmpty)
          ? normalizedLink
          : null,
    );

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertAdvertisement(created);
    }

    _fallbackAds.removeWhere((a) => a.id == created.id);
    _fallbackAds.add(created);
    return true;
  }

  /// Advertisement: Update in Cloud Firestore
  Future<bool> updateAdvertisement(AdvertisementModel ad) async {
    final normalizedLink = ad.linkUrl?.trim();
    final updated = ad.copyWith(
      linkUrl: (normalizedLink != null && normalizedLink.isNotEmpty)
          ? normalizedLink
          : null,
      clearLinkUrl: normalizedLink == null || normalizedLink.isEmpty,
    );

    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.upsertAdvertisement(updated);
    }

    final index = _fallbackAds.indexWhere((a) => a.id == updated.id);
    if (index != -1) {
      _fallbackAds[index] = updated;
    }
    return index != -1 || FirestoreCatalogService.isAvailable;
  }

  /// Advertisement: Delete from Cloud Firestore
  Future<bool> deleteAdvertisement(int id) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.deleteAdvertisement(id);
    }
    _fallbackAds.removeWhere((a) => a.id == id);
    return true;
  }

  // ==========================================
  // Home Screen Configuration (Manage Home Screen)
  // ==========================================
  static HomeConfigModel _fallbackHomeConfig = HomeConfigModel.defaults();

  Future<HomeConfigModel> getHomeConfig() async {
    if (FirestoreCatalogService.isAvailable) {
      try {
        final config = await _firestoreService.getHomeConfig();
        _fallbackHomeConfig = config;
        return config;
      } catch (e) {
        debugPrint('[PackageRepository] getHomeConfig Firestore error: $e');
      }
    }
    return _fallbackHomeConfig;
  }

  Stream<HomeConfigModel> watchHomeConfig() async* {
    if (FirestoreCatalogService.isAvailable) {
      try {
        await for (final config in _firestoreService.watchHomeConfig()) {
          _fallbackHomeConfig = config;
          yield config;
        }
        return;
      } catch (e) {
        debugPrint('[PackageRepository] watchHomeConfig Firestore error: $e');
      }
    }
    yield _fallbackHomeConfig;
  }

  Future<bool> saveHomeConfig(HomeConfigModel config) async {
    if (FirestoreCatalogService.isAvailable) {
      await _firestoreService.saveHomeConfig(config);
    }
    _fallbackHomeConfig = config;
    return true;
  }

  /// Upload image binary to Cloudinary folder ('packages', 'advertisements', etc.)
  /// Returns the public HTTPS download URL of the uploaded image
  Future<String> uploadImage({
    required Uint8List bytes,
    required String originalName,
    String bucket = CloudinaryStorageService.packagesFolder,
    String prefix = 'dest',
  }) async {
    if (CloudinaryStorageService.isAvailable) {
      try {
        final downloadUrl = await _storageService.uploadImage(
          bytes: bytes,
          originalName: originalName,
          folder: bucket,
          prefix: prefix,
        );
        debugPrint(
          '[PackageRepository] Image uploaded to Cloudinary ($bucket): $downloadUrl',
        );
        return downloadUrl;
      } catch (e) {
        debugPrint('[PackageRepository] uploadImage error: $e');
        rethrow;
      }
    }
    return originalName;
  }

  /// Delete an image reference (client unsigned preset safely skips remote delete)
  Future<bool> deleteImage({
    required String? imageUrlOrPath,
    String bucket = CloudinaryStorageService.packagesFolder,
  }) async {
    return _storageService.deleteFile(
      imageUrlOrPath: imageUrlOrPath,
      folder: bucket,
    );
  }
}
