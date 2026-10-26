import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../models/category_model.dart';
import '../models/subcategory_model.dart';
import '../models/package_model.dart';
import '../models/car_price_model.dart';
import '../models/trip_date_model.dart';
import '../models/advertisement_model.dart';

class PackageRepository {
  SupabaseClient? get _client {
    if (!SupabaseConfig.isConfigured) return null;
    return Supabase.instance.client;
  }

  /// 1. Fetch Categories (Ordered Ascending by name)
  Future<List<CategoryModel>> getCategories() async {
    if (_client != null) {
      try {
        final data = await _client!.from('categories').select().order('name', ascending: true);
        final list = (data as List).map((e) => CategoryModel.fromJson(e)).toList();
        if (list.isNotEmpty) {
          debugPrint('[PackageRepository] Fetched ${list.length} categories from Supabase');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getCategories error: $e');
      }
    }

    final fallback = List<CategoryModel>.from(_fallbackCategories);
    fallback.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return fallback;
  }

  /// 2. Fetch Subcategories by Category (Ordered Ascending by name)
  Future<List<SubcategoryModel>> getSubcategories(int categoryId) async {
    if (_client != null) {
      try {
        final data = await _client!
            .from('subcategories')
            .select()
            .eq('category_id', categoryId)
            .order('name', ascending: true);
        final list = (data as List).map((e) => SubcategoryModel.fromJson(e)).toList();
        if (list.isNotEmpty) {
          debugPrint('[PackageRepository] Fetched ${list.length} subcategories for category $categoryId from Supabase');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getSubcategories error: $e');
      }
    }

    final fallback = _fallbackSubcategories
        .where((s) => s.categoryId == categoryId)
        .toList();
    fallback.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return fallback;
  }

  /// 3. Fetch Packages by Subcategory
  Future<List<PackageModel>> getPackagesBySubcategory(int subcategoryId) async {
    if (_client != null) {
      try {
        final data = await _client!
            .from('packages')
            .select()
            .eq('subcategory_id', subcategoryId)
            .order('id');
        final list = (data as List).map((e) => PackageModel.fromJson(e)).toList();
        if (list.isNotEmpty) {
          debugPrint('[PackageRepository] Fetched ${list.length} packages for subcategory $subcategoryId from Supabase');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getPackagesBySubcategory error: $e');
      }
    }

    return _fallbackPackages
        .where((p) => p.subcategoryId == subcategoryId)
        .toList();
  }

  /// 4. Fetch All Featured / Popular Packages (shown on Tourist Home Screen)
  Future<List<PackageModel>> getFeaturedPackages() async {
    if (_client != null) {
      try {
        final data = await _client!
            .from('packages')
            .select()
            .eq('is_popular', true)
            .order('id', ascending: false);
        final list = (data as List).map((e) => PackageModel.fromJson(e)).toList();
        if (list.isNotEmpty) {
          debugPrint('[PackageRepository] Fetched ${list.length} popular packages from Supabase');
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getFeaturedPackages is_popular error: $e');
        // Fallback to limit 8 if is_popular column is not yet queried or empty
        try {
          final fallbackData = await _client!.from('packages').select().limit(8);
          final fallbackList = (fallbackData as List).map((e) => PackageModel.fromJson(e)).toList();
          if (fallbackList.isNotEmpty) return fallbackList;
        } catch (_) {}
      }
    }

    final popular = _fallbackPackages.where((p) => p.isPopular).toList();
    return popular.isNotEmpty ? popular : _fallbackPackages.take(4).toList();
  }

  /// 4b. Fetch All Packages (for Admin Management)
  Future<List<PackageModel>> getAllPackages() async {
    if (_client != null) {
      try {
        final data = await _client!.from('packages').select().order('id');
        final list = (data as List).map((e) => PackageModel.fromJson(e)).toList();
        if (list.isNotEmpty) {
          return list;
        }
      } catch (e) {
        debugPrint('[PackageRepository] getAllPackages error: $e');
      }
    }

    return _fallbackPackages;
  }

  /// 4c. Toggle Popular Package Status
  Future<bool> togglePackagePopular(int packageId, bool isPopular) async {
    if (_client != null) {
      try {
        await _client!
            .from('packages')
            .update({'is_popular': isPopular})
            .eq('id', packageId);
        return true;
      } catch (e) {
        debugPrint('[PackageRepository] togglePackagePopular error: $e');
        rethrow;
      }
    }

    final index = _fallbackPackages.indexWhere((p) => p.id == packageId);
    if (index != -1) {
      _fallbackPackages[index] = _fallbackPackages[index].copyWith(isPopular: isPopular);
      return true;
    }
    return false;
  }

  /// 5. Fetch Car Prices for Family Tour Package
  Future<CarPriceModel?> getCarPrice(int packageId) async {
    if (_client != null) {
      try {
        final data = await _client!
            .from('car_prices')
            .select()
            .eq('package_id', packageId)
            .maybeSingle();
        if (data != null) return CarPriceModel.fromJson(data);
      } catch (e) {
        // Fallback
      }
    }

    return _fallbackCarPrices.cast<CarPriceModel?>().firstWhere(
          (c) => c?.packageId == packageId,
          orElse: () => null,
        );
  }

  Future<CarPriceModel?> getCarPriceByPackage(int packageId) => getCarPrice(packageId);

  /// 6. Fetch Scheduled Trip Dates for Regular Tour Package
  Future<List<TripDateModel>> getTripDates(int packageId) async {
    if (_client != null) {
      try {
        final data = await _client!
            .from('trip_dates')
            .select()
            .eq('package_id', packageId)
            .order('departure_date');
        return (data as List).map((e) => TripDateModel.fromJson(e)).toList();
      } catch (e) {
        // Fallback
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

  /// 7. Fetch Advertisements
  Future<List<AdvertisementModel>> getAdvertisements() async {
    if (_client != null) {
      try {
        final data = await _client!.from('advertisements').select().limit(5);
        return (data as List).map((e) => AdvertisementModel.fromJson(e)).toList();
      } catch (e) {
        // Fallback
      }
    }

    return _fallbackAds;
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

  /// Fetch all subcategories across all categories (Ordered Ascending by name)
  Future<List<SubcategoryModel>> getAllSubcategories() async {
    if (_client != null) {
      try {
        final data = await _client!.from('subcategories').select().order('name', ascending: true);
        return (data as List).map((e) => SubcategoryModel.fromJson(e)).toList();
      } catch (e) {
        debugPrint('getAllSubcategories error: $e');
      }
    }
    final fallback = List<SubcategoryModel>.from(_fallbackSubcategories);
    fallback.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return fallback;
  }

  /// Package: Create
  Future<PackageModel> createPackage(PackageModel package) async {
    if (_client != null) {
      try {
        final payload = {
          'name': package.name,
          'category_id': package.categoryId,
          'subcategory_id': package.subcategoryId,
          'price': package.price,
          'picture1': package.picture1,
          'picture2': package.picture2,
          'picture3': package.picture3,
          'detail': package.detail,
          'no_of_days': package.noOfDays,
          'is_popular': package.isPopular,
        };
        final data = await _client!.from('packages').insert(payload).select().single();
        final created = PackageModel.fromJson(data);
        _fallbackPackages.removeWhere((p) => p.id == created.id);
        _fallbackPackages.add(created);
        return created;
      } catch (e) {
        debugPrint('createPackage error: $e');
        rethrow;
      }
    }
    final newPkg = PackageModel(
      id: DateTime.now().millisecondsSinceEpoch % 100000,
      name: package.name,
      categoryId: package.categoryId,
      subcategoryId: package.subcategoryId,
      price: package.price,
      picture1: package.picture1,
      picture2: package.picture2,
      picture3: package.picture3,
      detail: package.detail,
      noOfDays: package.noOfDays,
      isPopular: package.isPopular,
    );
    _fallbackPackages.add(newPkg);
    return newPkg;
  }

  /// Package: Update
  Future<bool> updatePackage(PackageModel package) async {
    if (_client != null) {
      try {
        await _client!.from('packages').update({
          'name': package.name,
          'category_id': package.categoryId,
          'subcategory_id': package.subcategoryId,
          'price': package.price,
          'picture1': package.picture1,
          'picture2': package.picture2,
          'picture3': package.picture3,
          'detail': package.detail,
          'no_of_days': package.noOfDays,
          'is_popular': package.isPopular,
        }).eq('id', package.id);
        final index = _fallbackPackages.indexWhere((p) => p.id == package.id);
        if (index != -1) {
          _fallbackPackages[index] = package;
        }
        return true;
      } catch (e) {
        debugPrint('updatePackage error: $e');
        rethrow;
      }
    }
    final index = _fallbackPackages.indexWhere((p) => p.id == package.id);
    if (index != -1) {
      _fallbackPackages[index] = package;
      return true;
    }
    return false;
  }

  /// Package: Delete
  Future<bool> deletePackage(int packageId) async {
    if (_client != null) {
      try {
        await _client!.from('packages').delete().eq('id', packageId);
        _fallbackPackages.removeWhere((p) => p.id == packageId);
        return true;
      } catch (e) {
        debugPrint('deletePackage error: $e');
        rethrow;
      }
    }
    _fallbackPackages.removeWhere((p) => p.id == packageId);
    return true;
  }

  /// Category: Create
  Future<CategoryModel> createCategory(String name) async {
    if (_client != null) {
      try {
        final data = await _client!.from('categories').insert({'name': name}).select().single();
        final newCat = CategoryModel.fromJson(data);
        _fallbackCategories.removeWhere((c) => c.id == newCat.id);
        _fallbackCategories.add(newCat);
        return newCat;
      } catch (e) {
        debugPrint('createCategory error: $e');
        rethrow;
      }
    }
    final newCat = CategoryModel(id: DateTime.now().millisecondsSinceEpoch % 10000, name: name);
    _fallbackCategories.add(newCat);
    return newCat;
  }

  /// Category: Update
  Future<bool> updateCategory(int id, String name) async {
    if (_client != null) {
      try {
        await _client!.from('categories').update({'name': name}).eq('id', id);
        final index = _fallbackCategories.indexWhere((c) => c.id == id);
        if (index != -1) {
          _fallbackCategories[index] = CategoryModel(id: id, name: name);
        }
        return true;
      } catch (e) {
        debugPrint('updateCategory error: $e');
        rethrow;
      }
    }
    final index = _fallbackCategories.indexWhere((c) => c.id == id);
    if (index != -1) {
      _fallbackCategories[index] = CategoryModel(id: id, name: name);
      return true;
    }
    return false;
  }

  /// Category: Delete
  Future<bool> deleteCategory(int id) async {
    if (_client != null) {
      try {
        await _client!.from('categories').delete().eq('id', id);
        _fallbackCategories.removeWhere((c) => c.id == id);
        return true;
      } catch (e) {
        debugPrint('deleteCategory error: $e');
        rethrow;
      }
    }
    _fallbackCategories.removeWhere((c) => c.id == id);
    return true;
  }

  /// Subcategory: Create
  Future<SubcategoryModel> createSubcategory(SubcategoryModel subcat) async {
    if (_client != null) {
      try {
        final payload = {
          'name': subcat.name,
          'category_id': subcat.categoryId,
          'picture': subcat.picture,
          'detail': subcat.detail,
        };
        final data = await _client!.from('subcategories').insert(payload).select().single();
        final created = SubcategoryModel.fromJson(data);
        _fallbackSubcategories.removeWhere((s) => s.id == created.id);
        _fallbackSubcategories.add(created);
        return created;
      } catch (e) {
        debugPrint('createSubcategory error: $e');
        rethrow;
      }
    }
    final newSub = SubcategoryModel(
      id: DateTime.now().millisecondsSinceEpoch % 10000,
      name: subcat.name,
      categoryId: subcat.categoryId,
      picture: subcat.picture,
      detail: subcat.detail,
    );
    _fallbackSubcategories.add(newSub);
    return newSub;
  }

  /// Subcategory: Update
  Future<bool> updateSubcategory(SubcategoryModel subcat) async {
    if (_client != null) {
      try {
        await _client!.from('subcategories').update({
          'name': subcat.name,
          'category_id': subcat.categoryId,
          'picture': subcat.picture,
          'detail': subcat.detail,
        }).eq('id', subcat.id);
        final index = _fallbackSubcategories.indexWhere((s) => s.id == subcat.id);
        if (index != -1) {
          _fallbackSubcategories[index] = subcat;
        }
        return true;
      } catch (e) {
        debugPrint('updateSubcategory error: $e');
        rethrow;
      }
    }
    final index = _fallbackSubcategories.indexWhere((s) => s.id == subcat.id);
    if (index != -1) {
      _fallbackSubcategories[index] = subcat;
      return true;
    }
    return false;
  }

  /// Subcategory: Delete
  Future<bool> deleteSubcategory(int id) async {
    if (_client != null) {
      try {
        await _client!.from('subcategories').delete().eq('id', id);
        _fallbackSubcategories.removeWhere((s) => s.id == id);
        return true;
      } catch (e) {
        debugPrint('deleteSubcategory error: $e');
        rethrow;
      }
    }
    _fallbackSubcategories.removeWhere((s) => s.id == id);
    return true;
  }

  /// Car Price: Save (Insert or Update)
  Future<bool> saveCarPrice(CarPriceModel carPrice) async {
    if (_client != null) {
      try {
        final payload = {
          'package_id': carPrice.packageId,
          'car1_price': carPrice.car1Price,
          'car2_price': carPrice.car2Price,
          'car3_price': carPrice.car3Price,
        };
        if (carPrice.id > 0) {
          await _client!.from('car_prices').update(payload).eq('id', carPrice.id);
        } else {
          await _client!.from('car_prices').insert(payload);
        }
        final index = _fallbackCarPrices.indexWhere((c) => c.packageId == carPrice.packageId);
        if (index != -1) {
          _fallbackCarPrices[index] = carPrice;
        } else {
          _fallbackCarPrices.add(carPrice);
        }
        return true;
      } catch (e) {
        debugPrint('saveCarPrice error: $e');
        rethrow;
      }
    }
    final index = _fallbackCarPrices.indexWhere((c) => c.packageId == carPrice.packageId);
    if (index != -1) {
      _fallbackCarPrices[index] = carPrice;
    } else {
      _fallbackCarPrices.add(carPrice);
    }
    return true;
  }

  /// Trip Date: Create
  Future<bool> createTripDate(int packageId, String departureDate) async {
    if (_client != null) {
      try {
        await _client!.from('trip_dates').insert({
          'package_id': packageId,
          'departure_date': departureDate,
        });
        _fallbackTripDates.add(TripDateModel(
          id: DateTime.now().millisecondsSinceEpoch % 10000,
          packageId: packageId,
          departureDate: departureDate,
        ));
        return true;
      } catch (e) {
        debugPrint('createTripDate error: $e');
        rethrow;
      }
    }
    _fallbackTripDates.add(TripDateModel(
      id: DateTime.now().millisecondsSinceEpoch % 10000,
      packageId: packageId,
      departureDate: departureDate,
    ));
    return true;
  }

  /// Trip Date: Delete
  Future<bool> deleteTripDate(int id) async {
    if (_client != null) {
      try {
        await _client!.from('trip_dates').delete().eq('id', id);
        _fallbackTripDates.removeWhere((d) => d.id == id);
        return true;
      } catch (e) {
        debugPrint('deleteTripDate error: $e');
        rethrow;
      }
    }
    _fallbackTripDates.removeWhere((d) => d.id == id);
    return true;
  }

  /// Advertisement: Create
  Future<bool> createAdvertisement(String title, String companyName, String picture) async {
    if (_client != null) {
      try {
        await _client!.from('advertisements').insert({
          'title': title,
          'company_name': companyName,
          'picture': picture,
        });
        _fallbackAds.add(AdvertisementModel(
          id: DateTime.now().millisecondsSinceEpoch % 10000,
          title: title,
          companyName: companyName,
          picture: picture,
        ));
        return true;
      } catch (e) {
        debugPrint('createAdvertisement error: $e');
        rethrow;
      }
    }
    _fallbackAds.add(AdvertisementModel(
      id: DateTime.now().millisecondsSinceEpoch % 10000,
      title: title,
      companyName: companyName,
      picture: picture,
    ));
    return true;
  }

  /// Advertisement: Delete
  Future<bool> deleteAdvertisement(int id) async {
    if (_client != null) {
      try {
        await _client!.from('advertisements').delete().eq('id', id);
        _fallbackAds.removeWhere((a) => a.id == id);
        return true;
      } catch (e) {
        debugPrint('deleteAdvertisement error: $e');
        rethrow;
      }
    }
    _fallbackAds.removeWhere((a) => a.id == id);
    return true;
  }

  /// Upload image binary to Supabase Storage bucket ('packages', etc.)
  /// Returns the public URL of the uploaded image
  Future<String> uploadImage({
    required Uint8List bytes,
    required String originalName,
    String bucket = 'packages',
    String prefix = 'dest',
  }) async {
    if (_client != null) {
      try {
        final extension = originalName.contains('.')
            ? originalName.split('.').last.toLowerCase()
            : 'jpg';
        final fileName = '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}.$extension';

        String mimeType = 'image/jpeg';
        if (extension == 'png') mimeType = 'image/png';
        if (extension == 'webp') mimeType = 'image/webp';
        if (extension == 'gif') mimeType = 'image/gif';

        await _client!.storage.from(bucket).uploadBinary(
              fileName,
              bytes,
              fileOptions: FileOptions(contentType: mimeType, upsert: true),
            );

        final publicUrl = _client!.storage.from(bucket).getPublicUrl(fileName);
        debugPrint('[PackageRepository] Image uploaded to Supabase Storage ($bucket): $publicUrl');
        return publicUrl;
      } catch (e) {
        debugPrint('[PackageRepository] uploadImage error: $e');
        rethrow;
      }
    }
    return originalName;
  }

  /// Delete an image from Supabase Storage bucket ('packages', etc.)
  /// Accepts either a full Supabase public URL or a file path/name
  Future<bool> deleteImage({
    required String? imageUrlOrPath,
    String bucket = 'packages',
  }) async {
    if (imageUrlOrPath == null || imageUrlOrPath.trim().isEmpty) return false;
    if (_client == null) return false;

    try {
      String cleanPath = imageUrlOrPath.trim();

      // If it's a full URL, extract the relative path inside the bucket
      if (cleanPath.startsWith('http://') || cleanPath.startsWith('https://')) {
        final bucketMarker = '/storage/v1/object/public/$bucket/';
        if (cleanPath.contains(bucketMarker)) {
          cleanPath = cleanPath.substring(cleanPath.indexOf(bucketMarker) + bucketMarker.length);
        } else {
          final altMarker = '/$bucket/';
          if (cleanPath.contains(altMarker)) {
            cleanPath = cleanPath.split(altMarker).last;
          } else {
            // Not a Supabase storage file in this bucket
            debugPrint('[PackageRepository] deleteImage skipped (not a Supabase URL in $bucket): $imageUrlOrPath');
            return false;
          }
        }
      }

      // Strip query parameters if present (e.g. ?t=...)
      if (cleanPath.contains('?')) {
        cleanPath = cleanPath.split('?').first;
      }

      if (cleanPath.isEmpty) return false;

      cleanPath = Uri.decodeComponent(cleanPath);

      debugPrint('[PackageRepository] Deleting old image from Supabase Storage ($bucket): $cleanPath');
      await _client!.storage.from(bucket).remove([cleanPath]);
      return true;
    } catch (e) {
      debugPrint('[PackageRepository] deleteImage warning (ignored): $e');
      return false;
    }
  }
}
