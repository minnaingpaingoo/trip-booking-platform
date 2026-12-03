import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/advertisement_model.dart';
import '../models/car_price_model.dart';
import '../models/category_model.dart';
import '../models/home_config_model.dart';
import '../models/hotel_model.dart';
import '../models/package_model.dart';
import '../models/subcategory_model.dart';
import '../models/trip_date_model.dart';
import '../models/vehicle_model.dart';

/// Cloud Firestore service for the entire tourist catalog:
/// - `categories`
/// - `subcategories`
/// - `packages` (all packages, by subcategory, and `is_popular == true`)
/// - `car_prices`
/// - `vehicles` (fleet master list & express seat layouts)
/// - `hotels` (partner hotels directory)
/// - `trip_dates` (scheduled departures & live express seat locks)
/// - `advertisements` (Our Sponsors & Partners)
///
/// Also handles Admin CRUD synchronization so updates from the Admin Portal
/// appear immediately on mobile and web clients.
class FirestoreCatalogService {
  static const String categoriesCollection = 'categories';
  static const String subcategoriesCollection = 'subcategories';
  static const String packagesCollection = 'packages';
  static const String carPricesCollection = 'car_prices';
  static const String vehiclesCollection = 'vehicles';
  static const String hotelsCollection = 'hotels';
  static const String tripDatesCollection = 'trip_dates';
  static const String advertisementsCollection = 'advertisements';
  static const String appSettingsCollection = 'app_settings';
  static const String homeConfigDocId = 'home_screen';

  static bool get isAvailable => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Generates the next incrementing integer ID for [collection] in Firestore.
  Future<int> nextId(String collection, {int minStart = 1}) async {
    if (!isAvailable) {
      return DateTime.now().millisecondsSinceEpoch % 100000;
    }
    final snapshot = await _db.collection(collection).get();
    var maxId = minStart - 1;
    for (final doc in snapshot.docs) {
      final raw = doc.data()['id'];
      final parsed = raw is int
          ? raw
          : (raw is num
              ? raw.toInt()
              : int.tryParse(raw?.toString() ?? doc.id) ?? 0);
      if (parsed > maxId) maxId = parsed;
    }
    return maxId + 1;
  }

  // =========================================================================
  // Categories
  // =========================================================================

  /// One-shot fetch of categories from Cloud Firestore (sorted A-Z by name).
  Future<List<CategoryModel>> getCategories() async {
    if (!isAvailable) return const [];
    final snapshot = await _db.collection(categoriesCollection).get();
    return _mapCategories(snapshot.docs);
  }

  /// Real-time stream of categories from Cloud Firestore (sorted A-Z by name).
  Stream<List<CategoryModel>> watchCategories() {
    return _db
        .collection(categoriesCollection)
        .snapshots()
        .where((snap) => snap.docs.isNotEmpty || !snap.metadata.isFromCache)
        .map((snapshot) => _mapCategories(snapshot.docs));
  }

  Future<void> upsertCategory(CategoryModel category) async {
    if (!isAvailable) return;
    await _db
        .collection(categoriesCollection)
        .doc(category.id.toString())
        .set(category.toJson(), SetOptions(merge: true));
    debugPrint(
      '[FirestoreCatalogService] Synced category #${category.id} (${category.name})',
    );
  }

  Future<void> deleteCategory(int id) async {
    if (!isAvailable) return;
    await _db.collection(categoriesCollection).doc(id.toString()).delete();
    debugPrint('[FirestoreCatalogService] Deleted category #$id');
  }

  // =========================================================================
  // Subcategories
  // =========================================================================

  /// Returns whether the `subcategories` collection has at least one document.
  Future<bool> hasAnySubcategories() async {
    if (!isAvailable) return false;
    final snapshot =
        await _db.collection(subcategoriesCollection).limit(1).get();
    return snapshot.docs.isNotEmpty;
  }

  /// One-shot fetch of subcategories for [categoryId] (sorted A-Z by name).
  ///
  /// Returns `null` if the `subcategories` collection has not been seeded yet.
  Future<List<SubcategoryModel>?> getSubcategories(int categoryId) async {
    if (!isAvailable) return null;
    final snapshot = await _db
        .collection(subcategoriesCollection)
        .where('category_id', isEqualTo: categoryId)
        .get();

    if (snapshot.docs.isEmpty) {
      final seeded = await hasAnySubcategories();
      if (!seeded) return null;
      return const [];
    }

    return _mapSubcategories(snapshot.docs);
  }

  /// Real-time stream of subcategories for [categoryId] (sorted A-Z by name).
  Stream<List<SubcategoryModel>> watchSubcategories(int categoryId) {
    return _db
        .collection(subcategoriesCollection)
        .where('category_id', isEqualTo: categoryId)
        .snapshots()
        .where((snap) => snap.docs.isNotEmpty || !snap.metadata.isFromCache)
        .map((snapshot) => _mapSubcategories(snapshot.docs));
  }

  /// Fetch all subcategories across all categories (sorted A-Z by name).
  Future<List<SubcategoryModel>> getAllSubcategories() async {
    if (!isAvailable) return const [];
    final snapshot = await _db.collection(subcategoriesCollection).get();
    return _mapSubcategories(snapshot.docs);
  }

  Future<void> upsertSubcategory(SubcategoryModel subcat) async {
    if (!isAvailable) return;
    await _db
        .collection(subcategoriesCollection)
        .doc(subcat.id.toString())
        .set(subcat.toJson(), SetOptions(merge: true));
    debugPrint(
      '[FirestoreCatalogService] Synced subcategory #${subcat.id} (${subcat.name})',
    );
  }

  Future<void> deleteSubcategory(int id) async {
    if (!isAvailable) return;
    await _db.collection(subcategoriesCollection).doc(id.toString()).delete();
    debugPrint('[FirestoreCatalogService] Deleted subcategory #$id');
  }

  // =========================================================================
  // Packages (Popular, By Subcategory, and All)
  // =========================================================================

  /// Returns whether the `packages` collection has at least one document.
  Future<bool> hasAnyPackages() async {
    if (!isAvailable) return false;
    final snapshot = await _db.collection(packagesCollection).limit(1).get();
    return snapshot.docs.isNotEmpty;
  }

  /// Fetch all packages (sorted ascending by ID).
  Future<List<PackageModel>> getAllPackages() async {
    if (!isAvailable) return const [];
    final snapshot = await _db.collection(packagesCollection).get();
    return _mapPackages(snapshot.docs);
  }

  /// Real-time stream of all packages from Cloud Firestore (skipping empty
  /// initial local-cache snapshots so the UI waits for the server response).
  Stream<List<PackageModel>> watchAllPackages() {
    return _db
        .collection(packagesCollection)
        .snapshots()
        .where((snap) => snap.docs.isNotEmpty || !snap.metadata.isFromCache)
        .map((snapshot) => _mapPackages(snapshot.docs));
  }

  /// Fetch packages belonging to [subcategoryId] (sorted ascending by ID).
  ///
  /// Returns `null` if the `packages` collection has not been seeded yet.
  Future<List<PackageModel>?> getPackagesBySubcategory(
    int subcategoryId,
  ) async {
    if (!isAvailable) return null;
    final all = await getAllPackages();
    if (all.isEmpty) return null;
    return all.where((p) => p.subcategoryId == subcategoryId).toList();
  }

  /// Real-time stream of packages belonging to [subcategoryId].
  Stream<List<PackageModel>> watchPackagesBySubcategory(int subcategoryId) {
    return watchAllPackages().map(
      (all) => all.where((p) => p.subcategoryId == subcategoryId).toList(),
    );
  }

  /// Fetch all packages belonging to [categoryId] across all subcategories.
  ///
  /// Returns `null` if the `packages` collection has not been seeded yet.
  Future<List<PackageModel>?> getPackagesByCategory(int categoryId) async {
    if (!isAvailable) return null;
    final all = await getAllPackages();
    if (all.isEmpty) return null;
    return all.where((p) => p.categoryId == categoryId).toList();
  }

  /// Real-time stream of all packages belonging to [categoryId].
  Stream<List<PackageModel>> watchPackagesByCategory(int categoryId) {
    return watchAllPackages().map(
      (all) => all.where((p) => p.categoryId == categoryId).toList(),
    );
  }

  /// One-shot fetch of Popular Tour Packages (`is_popular == true`).
  ///
  /// Filters in Dart across all `packages` documents so both `is_popular` and
  /// `isPopular` (and boolean/string representations) work reliably without
  /// composite index or query-cache mismatches.
  Future<List<PackageModel>?> getPopularPackages() async {
    if (!isAvailable) return null;
    final all = await getAllPackages();
    if (all.isEmpty) return null;

    final popular = all.where((p) => p.isPopular).toList();
    popular.sort((a, b) => b.id.compareTo(a.id));
    return popular;
  }

  /// Real-time stream of Popular Tour Packages (`is_popular == true`).
  Stream<List<PackageModel>> watchPopularPackages() {
    return watchAllPackages().map((all) {
      final popular = all.where((p) => p.isPopular).toList();
      popular.sort((a, b) => b.id.compareTo(a.id));
      return popular;
    });
  }

  Future<void> upsertPackage(PackageModel package) async {
    if (!isAvailable) return;
    await _db
        .collection(packagesCollection)
        .doc(package.id.toString())
        .set(package.toJson(), SetOptions(merge: true));
    debugPrint(
      '[FirestoreCatalogService] Synced package #${package.id} (${package.name})',
    );
  }

  Future<void> setPackagePopular(
    int packageId,
    bool isPopular, {
    PackageModel? packageData,
  }) async {
    if (!isAvailable) return;
    final docRef = _db.collection(packagesCollection).doc(packageId.toString());
    if (packageData != null) {
      await docRef.set(
        packageData.copyWith(isPopular: isPopular).toJson(),
        SetOptions(merge: true),
      );
    } else {
      await docRef.set(
        {'id': packageId, 'is_popular': isPopular},
        SetOptions(merge: true),
      );
    }
    debugPrint(
      '[FirestoreCatalogService] Updated is_popular=$isPopular for package #$packageId',
    );
  }

  Future<void> deletePackage(int packageId) async {
    if (!isAvailable) return;
    await _db.collection(packagesCollection).doc(packageId.toString()).delete();
    debugPrint('[FirestoreCatalogService] Deleted package #$packageId');
  }

  // =========================================================================
  // Car Prices (Family Tours)
  // =========================================================================

  Future<CarPriceModel?> getCarPrice(int packageId) async {
    if (!isAvailable) return null;
    final snapshot = await _db
        .collection(carPricesCollection)
        .where('package_id', isEqualTo: packageId)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return CarPriceModel.fromJson(doc.data(), docId: doc.id);
  }

  Future<void> upsertCarPrice(CarPriceModel carPrice) async {
    if (!isAvailable) return;
    final docId =
        carPrice.id > 0 ? carPrice.id.toString() : 'pkg_${carPrice.packageId}';
    await _db
        .collection(carPricesCollection)
        .doc(docId)
        .set(carPrice.toJson(), SetOptions(merge: true));
    debugPrint(
      '[FirestoreCatalogService] Synced car_price #$docId for package #${carPrice.packageId}',
    );
  }

  // =========================================================================
  // Trip Dates (Scheduled Departures)
  // =========================================================================

  Future<bool> hasAnyTripDates() async {
    if (!isAvailable) return false;
    final snapshot = await _db.collection(tripDatesCollection).limit(1).get();
    return snapshot.docs.isNotEmpty;
  }

  Future<List<TripDateModel>?> getTripDates(int packageId) async {
    if (!isAvailable) return null;
    final snapshot = await _db
        .collection(tripDatesCollection)
        .where('package_id', isEqualTo: packageId)
        .get();

    if (snapshot.docs.isEmpty) {
      final seeded = await hasAnyTripDates();
      if (!seeded) return null;
      return const [];
    }

    final list = snapshot.docs
        .map((doc) => TripDateModel.fromJson(doc.data(), docId: doc.id))
        .toList();
    list.sort((a, b) => a.departureDate.compareTo(b.departureDate));
    return list;
  }

  Future<void> upsertTripDate(TripDateModel tripDate) async {
    if (!isAvailable) return;
    await _db
        .collection(tripDatesCollection)
        .doc(tripDate.id.toString())
        .set(tripDate.toJson(), SetOptions(merge: true));
    debugPrint(
      '[FirestoreCatalogService] Synced trip_date #${tripDate.id} (${tripDate.departureDate})',
    );
  }

  Future<void> deleteTripDate(int id) async {
    if (!isAvailable) return;
    await _db.collection(tripDatesCollection).doc(id.toString()).delete();
    debugPrint('[FirestoreCatalogService] Deleted trip_date #$id');
  }

  /// Real-time stream of scheduled trip dates for [packageId].
  Stream<List<TripDateModel>> watchTripDates(int packageId) {
    return _db
        .collection(tripDatesCollection)
        .where('package_id', isEqualTo: packageId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => TripDateModel.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => a.departureDate.compareTo(b.departureDate));
      return list;
    });
  }

  /// Real-time stream of a single scheduled trip date (for live Express seat map).
  Stream<TripDateModel?> watchTripDate(int tripDateId) {
    return _db
        .collection(tripDatesCollection)
        .doc(tripDateId.toString())
        .snapshots()
        .map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return TripDateModel.fromJson(snap.data()!, docId: snap.id);
    });
  }

  /// Admin: Toggle manual guide/maintenance block for [seatCode] on [tripDateId].
  Future<void> toggleTripDateBlockedSeat({
    required int tripDateId,
    required String seatCode,
    required bool blocked,
  }) async {
    if (!isAvailable) return;
    final ref = _db.collection(tripDatesCollection).doc(tripDateId.toString());
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) return;
      final current = TripDateModel.fromJson(snap.data()!, docId: snap.id);
      if (current.isSeatBooked(seatCode)) return;
      final updatedBlocked = List<String>.from(current.blockedSeats);
      if (blocked) {
        if (!updatedBlocked.contains(seatCode)) updatedBlocked.add(seatCode);
      } else {
        updatedBlocked.remove(seatCode);
      }
      tx.set(ref, {'blocked_seats': updatedBlocked}, SetOptions(merge: true));
    });
  }

  // =========================================================================
  // Vehicles (Master Fleet & Express Seat Layouts)
  // =========================================================================

  Future<List<VehicleModel>> getVehicles() async {
    if (!isAvailable) return const [];
    final snapshot = await _db.collection(vehiclesCollection).get();
    return _mapVehicles(snapshot.docs);
  }

  Stream<List<VehicleModel>> watchVehicles() {
    return _db
        .collection(vehiclesCollection)
        .snapshots()
        .where((snap) => snap.docs.isNotEmpty || !snap.metadata.isFromCache)
        .map((snapshot) => _mapVehicles(snapshot.docs));
  }

  Future<void> upsertVehicle(VehicleModel vehicle) async {
    if (!isAvailable) return;
    await _db
        .collection(vehiclesCollection)
        .doc(vehicle.id.toString())
        .set(vehicle.toJson(), SetOptions(merge: true));
    debugPrint(
      '[FirestoreCatalogService] Synced vehicle #${vehicle.id} (${vehicle.name})',
    );
  }

  Future<void> deleteVehicle(int id) async {
    if (!isAvailable) return;
    await _db.collection(vehiclesCollection).doc(id.toString()).delete();
    debugPrint('[FirestoreCatalogService] Deleted vehicle #$id');
  }

  // =========================================================================
  // Hotels (Partner Hotels Directory)
  // =========================================================================

  Future<List<HotelModel>> getHotels() async {
    if (!isAvailable) return const [];
    final snapshot = await _db.collection(hotelsCollection).get();
    return _mapHotels(snapshot.docs);
  }

  Stream<List<HotelModel>> watchHotels() {
    return _db
        .collection(hotelsCollection)
        .snapshots()
        .where((snap) => snap.docs.isNotEmpty || !snap.metadata.isFromCache)
        .map((snapshot) => _mapHotels(snapshot.docs));
  }

  Future<void> upsertHotel(HotelModel hotel) async {
    if (!isAvailable) return;
    await _db
        .collection(hotelsCollection)
        .doc(hotel.id.toString())
        .set(hotel.toJson(), SetOptions(merge: true));
    debugPrint(
      '[FirestoreCatalogService] Synced hotel #${hotel.id} (${hotel.name})',
    );
  }

  Future<void> deleteHotel(int id) async {
    if (!isAvailable) return;
    await _db.collection(hotelsCollection).doc(id.toString()).delete();
    debugPrint('[FirestoreCatalogService] Deleted hotel #$id');
  }

  // =========================================================================
  // Sponsors / Advertisements
  // =========================================================================

  /// One-shot fetch of sponsors/advertisements from Cloud Firestore.
  Future<List<AdvertisementModel>> getAdvertisements({int? limit}) async {
    if (!isAvailable) return const [];
    final snapshot = await _db.collection(advertisementsCollection).get();
    final ads = _mapAdvertisements(snapshot.docs);
    if (limit != null && ads.length > limit) {
      return ads.take(limit).toList();
    }
    return ads;
  }

  /// Real-time stream of sponsors/advertisements from Cloud Firestore.
  Stream<List<AdvertisementModel>> watchAdvertisements() {
    return _db
        .collection(advertisementsCollection)
        .snapshots()
        .where((snap) => snap.docs.isNotEmpty || !snap.metadata.isFromCache)
        .map((snapshot) => _mapAdvertisements(snapshot.docs));
  }

  Future<void> upsertAdvertisement(AdvertisementModel ad) async {
    if (!isAvailable) return;
    await _db
        .collection(advertisementsCollection)
        .doc(ad.id.toString())
        .set(ad.toJson(), SetOptions(merge: true));
    debugPrint(
      '[FirestoreCatalogService] Synced advertisement #${ad.id} (${ad.title})',
    );
  }

  Future<void> deleteAdvertisement(int id) async {
    if (!isAvailable) return;
    await _db.collection(advertisementsCollection).doc(id.toString()).delete();
    debugPrint('[FirestoreCatalogService] Deleted advertisement #$id');
  }

  // =========================================================================
  // Home Screen Configuration (Section Visibility & Hero Slides)
  // =========================================================================

  Future<HomeConfigModel> getHomeConfig() async {
    if (!isAvailable) return HomeConfigModel.defaults();
    final doc = await _db
        .collection(appSettingsCollection)
        .doc(homeConfigDocId)
        .get();
    if (!doc.exists || doc.data() == null) {
      return HomeConfigModel.defaults();
    }
    return HomeConfigModel.fromJson(doc.data());
  }

  Stream<HomeConfigModel> watchHomeConfig() {
    return _db
        .collection(appSettingsCollection)
        .doc(homeConfigDocId)
        .snapshots()
        .map((snap) {
      if (!snap.exists || snap.data() == null) {
        return HomeConfigModel.defaults();
      }
      return HomeConfigModel.fromJson(snap.data());
    });
  }

  Future<void> saveHomeConfig(HomeConfigModel config) async {
    if (!isAvailable) return;
    await _db
        .collection(appSettingsCollection)
        .doc(homeConfigDocId)
        .set(
          {
            ...config.toJson(),
            'updated_at': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
    debugPrint('[FirestoreCatalogService] Saved home_screen config');
  }

  // =========================================================================
  // Mapping & Sorting Helpers
  // =========================================================================

  static List<CategoryModel> _mapCategories(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = docs
        .map((doc) => CategoryModel.fromJson(doc.data(), docId: doc.id))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  static List<SubcategoryModel> _mapSubcategories(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = docs
        .map((doc) => SubcategoryModel.fromJson(doc.data(), docId: doc.id))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  static List<PackageModel> _mapPackages(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {
    bool descendingById = false,
  }) {
    final list = docs
        .map((doc) => PackageModel.fromJson(doc.data(), docId: doc.id))
        .toList();
    list.sort(
      (a, b) => descendingById ? b.id.compareTo(a.id) : a.id.compareTo(b.id),
    );
    return list;
  }

  static List<AdvertisementModel> _mapAdvertisements(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = docs
        .map((doc) => AdvertisementModel.fromJson(doc.data(), docId: doc.id))
        .toList();
    list.sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  static List<VehicleModel> _mapVehicles(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = docs
        .map((doc) => VehicleModel.fromJson(doc.data(), docId: doc.id))
        .toList();
    list.sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  static List<HotelModel> _mapHotels(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = docs
        .map((doc) => HotelModel.fromJson(doc.data(), docId: doc.id))
        .toList();
    list.sort((a, b) {
      final priceCmp = a.extraPrice.compareTo(b.extraPrice);
      if (priceCmp != 0) return priceCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }
}
