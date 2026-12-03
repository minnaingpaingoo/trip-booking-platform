import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/booking_model.dart';
import '../data/models/hotel_model.dart';
import '../data/models/package_model.dart';
import '../data/models/category_model.dart';
import '../data/models/subcategory_model.dart';
import '../data/models/vehicle_model.dart';
import 'providers.dart';

// Currently selected tab index in the Admin Sidebar
final adminSelectedTabProvider = StateProvider<int>((ref) => 0);

// Search query filter in Admin screens
final adminSearchQueryProvider = StateProvider<String>((ref) => '');

// Booking filter tab (All = -1, Pending = 0, Confirmed = 1, Cancelled = 2)
final adminBookingStatusFilterProvider = StateProvider<int>((ref) => -1);

/// Admin Bookings StateNotifier
class AdminBookingsNotifier
    extends StateNotifier<AsyncValue<List<BookingModel>>> {
  final Ref _ref;

  AdminBookingsNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadBookings();
  }

  Future<void> loadBookings() async {
    state = const AsyncValue.loading();
    try {
      final repo = _ref.read(bookingRepositoryProvider);
      final bookings = await repo.getAllBookingsAdmin();
      state = AsyncValue.data(bookings);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> confirmBooking(int id) async {
    final existing = state.asData?.value.cast<BookingModel?>().firstWhere(
          (b) => b?.id == id,
          orElse: () => null,
        );
    // Never allow confirming bookings already cancelled by admin or user
    if (existing != null && existing.isCancelled) {
      return false;
    }
    final repo = _ref.read(bookingRepositoryProvider);
    final ok = await repo.updateBookingStatusAdmin(id, 1);
    if (ok) await loadBookings();
    return ok;
  }

  Future<bool> markBalancePaid(BookingModel booking) async {
    final repo = _ref.read(bookingRepositoryProvider);
    final ok = await repo.markBalancePaidAdmin(booking);
    if (ok) await loadBookings();
    return ok;
  }

  Future<bool> cancelBooking(int id) async {
    final repo = _ref.read(bookingRepositoryProvider);
    final ok = await repo.updateBookingStatusAdmin(id, 2, cancelBy: 'a');
    if (ok) await loadBookings();
    return ok;
  }

  Future<bool> deleteBooking(int id) async {
    final repo = _ref.read(bookingRepositoryProvider);
    final ok = await repo.deleteBookingAdmin(id);
    if (ok) await loadBookings();
    return ok;
  }
}

final adminBookingsProvider =
    StateNotifierProvider<
      AdminBookingsNotifier,
      AsyncValue<List<BookingModel>>
    >((ref) {
      return AdminBookingsNotifier(ref);
    });

/// Admin Packages StateNotifier
class AdminPackagesNotifier
    extends StateNotifier<AsyncValue<List<PackageModel>>> {
  final Ref _ref;

  AdminPackagesNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadPackages();
  }

  Future<void> loadPackages() async {
    state = const AsyncValue.loading();
    try {
      final repo = _ref.read(packageRepositoryProvider);
      final pkgs = await repo.getAllPackages();
      state = AsyncValue.data(pkgs);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> togglePopular(int id, bool isPopular) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.togglePackagePopular(id, isPopular);
    if (ok) {
      await loadPackages();
      _ref.invalidate(featuredPackagesProvider);
    }
    return ok;
  }

  Future<bool> addPackage(PackageModel pkg) async {
    final repo = _ref.read(packageRepositoryProvider);
    await repo.createPackage(pkg);
    await loadPackages();
    _ref.invalidate(featuredPackagesProvider);
    return true;
  }

  Future<bool> updatePackage(PackageModel pkg) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.updatePackage(pkg);
    if (ok) {
      await loadPackages();
      _ref.invalidate(featuredPackagesProvider);
    }
    return ok;
  }

  Future<bool> deletePackage(int id) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.deletePackage(id);
    if (ok) {
      await loadPackages();
      _ref.invalidate(featuredPackagesProvider);
    }
    return ok;
  }
}

final adminPackagesProvider =
    StateNotifierProvider<
      AdminPackagesNotifier,
      AsyncValue<List<PackageModel>>
    >((ref) {
      return AdminPackagesNotifier(ref);
    });

/// Live count of popular packages currently active on Tourist Home Screen
final adminPopularCountProvider = Provider<int>((ref) {
  final packagesAsync = ref.watch(adminPackagesProvider);
  return packagesAsync.when(
    data: (pkgs) => pkgs.where((p) => p.isPopular).length,
    loading: () => 0,
    error: (err, stack) => 0,
  );
});


/// Admin Categories StateNotifier
class AdminCategoriesNotifier
    extends StateNotifier<AsyncValue<List<CategoryModel>>> {
  final Ref _ref;

  AdminCategoriesNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadCategories();
  }

  Future<void> loadCategories() async {
    state = const AsyncValue.loading();
    try {
      final repo = _ref.read(packageRepositoryProvider);
      final cats = await repo.getCategories();
      state = AsyncValue.data(cats);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> addCategory(String name) async {
    final repo = _ref.read(packageRepositoryProvider);
    await repo.createCategory(name);
    await loadCategories();
    _ref.invalidate(categoriesProvider);
    return true;
  }

  Future<bool> updateCategory(int id, String name) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.updateCategory(id, name);
    if (ok) {
      await loadCategories();
      _ref.invalidate(categoriesProvider);
    }
    return ok;
  }

  Future<bool> deleteCategory(int id) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.deleteCategory(id);
    if (ok) {
      await loadCategories();
      _ref.invalidate(categoriesProvider);
      _ref.invalidate(subcategoriesProvider);
      _ref.read(adminSubcategoriesProvider.notifier).loadSubcategories();
    }
    return ok;
  }
}

final adminCategoriesProvider =
    StateNotifierProvider<
      AdminCategoriesNotifier,
      AsyncValue<List<CategoryModel>>
    >((ref) {
      return AdminCategoriesNotifier(ref);
    });

/// Admin Subcategories StateNotifier
class AdminSubcategoriesNotifier
    extends StateNotifier<AsyncValue<List<SubcategoryModel>>> {
  final Ref _ref;

  AdminSubcategoriesNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadSubcategories();
  }

  Future<void> loadSubcategories() async {
    state = const AsyncValue.loading();
    try {
      final repo = _ref.read(packageRepositoryProvider);
      final subs = await repo.getAllSubcategories();
      state = AsyncValue.data(subs);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> addSubcategory(SubcategoryModel subcat) async {
    final repo = _ref.read(packageRepositoryProvider);
    await repo.createSubcategory(subcat);
    await loadSubcategories();
    _ref.invalidate(subcategoriesProvider);
    return true;
  }

  Future<bool> updateSubcategory(SubcategoryModel subcat) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.updateSubcategory(subcat);
    if (ok) {
      await loadSubcategories();
      _ref.invalidate(subcategoriesProvider);
    }
    return ok;
  }

  Future<bool> deleteSubcategory(int id) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.deleteSubcategory(id);
    if (ok) {
      await loadSubcategories();
      _ref.invalidate(subcategoriesProvider);
    }
    return ok;
  }
}

final adminSubcategoriesProvider =
    StateNotifierProvider<
      AdminSubcategoriesNotifier,
      AsyncValue<List<SubcategoryModel>>
    >((ref) {
      return AdminSubcategoriesNotifier(ref);
    });

/// Admin Vehicles Master Fleet StateNotifier
class AdminVehiclesNotifier
    extends StateNotifier<AsyncValue<List<VehicleModel>>> {
  final Ref _ref;

  AdminVehiclesNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadVehicles();
  }

  Future<void> loadVehicles() async {
    state = const AsyncValue.loading();
    try {
      final repo = _ref.read(packageRepositoryProvider);
      final list = await repo.getVehicles();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> addVehicle(VehicleModel vehicle) async {
    final repo = _ref.read(packageRepositoryProvider);
    await repo.createVehicle(vehicle);
    await loadVehicles();
    _ref.invalidate(vehiclesProvider);
    return true;
  }

  Future<bool> updateVehicle(VehicleModel vehicle) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.updateVehicle(vehicle);
    if (ok) {
      await loadVehicles();
      _ref.invalidate(vehiclesProvider);
    }
    return ok;
  }

  Future<bool> deleteVehicle(int id) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.deleteVehicle(id);
    if (ok) {
      await loadVehicles();
      _ref.invalidate(vehiclesProvider);
    }
    return ok;
  }

  Future<void> seedDefaultFleet() async {
    final repo = _ref.read(packageRepositoryProvider);
    await repo.seedDefaultVehicles();
    await loadVehicles();
    _ref.invalidate(vehiclesProvider);
  }
}

final adminVehiclesProvider =
    StateNotifierProvider<
      AdminVehiclesNotifier,
      AsyncValue<List<VehicleModel>>
    >((ref) {
      return AdminVehiclesNotifier(ref);
    });

/// Admin Partner Hotels Directory StateNotifier
class AdminHotelsNotifier extends StateNotifier<AsyncValue<List<HotelModel>>> {
  final Ref _ref;

  AdminHotelsNotifier(this._ref) : super(const AsyncValue.loading()) {
    loadHotels();
  }

  Future<void> loadHotels() async {
    state = const AsyncValue.loading();
    try {
      final repo = _ref.read(packageRepositoryProvider);
      final list = await repo.getHotels();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> addHotel(HotelModel hotel) async {
    final repo = _ref.read(packageRepositoryProvider);
    await repo.createHotel(hotel);
    await loadHotels();
    _ref.invalidate(hotelsProvider);
    return true;
  }

  Future<bool> updateHotel(HotelModel hotel) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.updateHotel(hotel);
    if (ok) {
      await loadHotels();
      _ref.invalidate(hotelsProvider);
    }
    return ok;
  }

  Future<bool> deleteHotel(int id) async {
    final repo = _ref.read(packageRepositoryProvider);
    final ok = await repo.deleteHotel(id);
    if (ok) {
      await loadHotels();
      _ref.invalidate(hotelsProvider);
    }
    return ok;
  }
}

final adminHotelsProvider =
    StateNotifierProvider<AdminHotelsNotifier, AsyncValue<List<HotelModel>>>(
      (ref) {
        return AdminHotelsNotifier(ref);
      },
    );

/// Admin KPI Stats Provider
class AdminStats {
  final int totalBookings;
  final int pendingBookings;
  final int confirmedBookings;
  final int cancelledBookings;
  final int totalRevenue;
  final int totalPackages;
  final int totalCategories;
  final int totalSubcategories;

  AdminStats({
    required this.totalBookings,
    required this.pendingBookings,
    required this.confirmedBookings,
    required this.cancelledBookings,
    required this.totalRevenue,
    required this.totalPackages,
    required this.totalCategories,
    required this.totalSubcategories,
  });
}

final adminStatsProvider = Provider<AdminStats>((ref) {
  final bookingsAsync = ref.watch(adminBookingsProvider);
  final packagesAsync = ref.watch(adminPackagesProvider);
  final categoriesAsync = ref.watch(adminCategoriesProvider);
  final subcategoriesAsync = ref.watch(adminSubcategoriesProvider);

  final bookings = bookingsAsync.asData?.value ?? [];
  final packages = packagesAsync.asData?.value ?? [];
  final categories = categoriesAsync.asData?.value ?? [];
  final subcategories = subcategoriesAsync.asData?.value ?? [];

  int pending = 0;
  int confirmed = 0;
  int cancelled = 0;
  int revenue = 0;

  for (final b in bookings) {
    if (b.status == 0) pending++;
    if (b.status == 1) {
      confirmed++;
      revenue += b.totalPrice;
    }
    if (b.status == 2) cancelled++;
  }

  return AdminStats(
    totalBookings: bookings.length,
    pendingBookings: pending,
    confirmedBookings: confirmed,
    cancelledBookings: cancelled,
    totalRevenue: revenue,
    totalPackages: packages.length,
    totalCategories: categories.length,
    totalSubcategories: subcategories.length,
  );
});
