import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/package_repository.dart';
import '../data/repositories/booking_repository.dart';
import '../data/models/category_model.dart';
import '../data/models/package_model.dart';
import '../data/models/advertisement_model.dart';
import '../data/models/home_config_model.dart';
import '../data/models/hotel_model.dart';
import '../data/models/subcategory_model.dart';
import '../data/models/trip_date_model.dart';
import '../data/models/vehicle_model.dart';
import '../data/models/booking_model.dart';

// Repositories
final authRepositoryProvider = Provider((ref) => AuthRepository());
final packageRepositoryProvider = Provider((ref) => PackageRepository());
final bookingRepositoryProvider = Provider((ref) => BookingRepository());

// Auth State Notifier
class AuthNotifier extends StateNotifier<bool> {
  final AuthRepository _repo;
  final Ref _ref;

  AuthNotifier(this._repo, this._ref) : super(_repo.isAuthenticated) {
    if (_repo.isAuthenticated) {
      _repo.refreshProfile().then((_) {
        _ref.read(userProfileVersionProvider.notifier).state++;
      });
    }
    _repo.authStateChanges?.listen((user) async {
      state = user != null;
      if (user != null) {
        await _repo.refreshProfile();
      }
      _ref.read(userProfileVersionProvider.notifier).state++;
    });
  }

  Future<void> signIn(String email, String password) async {
    await _repo.signIn(email: email, password: password);
    state = _repo.isAuthenticated;
    _ref.read(userProfileVersionProvider.notifier).state++;
  }

  Future<void> signInAdmin(String email, String password) async {
    await _repo.signInAdmin(email: email, password: password);
    state = _repo.isAuthenticated;
    _ref.read(userProfileVersionProvider.notifier).state++;
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    await _repo.signUp(
      email: email,
      password: password,
      name: name,
      phone: phone,
    );
    state = _repo.isAuthenticated;
    _ref.read(userProfileVersionProvider.notifier).state++;
  }

  Future<bool> signInWithGoogle() async {
    final result = await _repo.signInWithGoogle();
    state = _repo.isAuthenticated;
    _ref.read(userProfileVersionProvider.notifier).state++;
    return result != null;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _repo.sendPasswordResetEmail(email);
  }

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? photoUrl,
  }) async {
    await _repo.updateProfile(name: name, phone: phone, photoUrl: photoUrl);
    _ref.read(userProfileVersionProvider.notifier).state++;
  }

  Future<void> signOut() async {
    await _repo.signOut();
    BookingRepository.clearLocalCache();
    state = false;
    _ref.read(userProfileVersionProvider.notifier).state++;
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, bool>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider), ref);
});

final userProfileVersionProvider = StateProvider<int>((ref) => 0);

/// Tracks the currently signed-in user's UID (or `null` when signed out)
/// so user-scoped providers like `myBookingsProvider` automatically reset
/// and reload whenever the user logs out or switches accounts.
final currentAuthUidProvider = Provider<String?>((ref) {
  ref.watch(authNotifierProvider);
  ref.watch(userProfileVersionProvider);
  return ref.watch(authRepositoryProvider).currentUser?.uid;
});

final userProfileProvider = Provider<Map<String, dynamic>>((ref) {
  ref.watch(authNotifierProvider);
  ref.watch(userProfileVersionProvider);
  return ref.watch(authRepositoryProvider).getUserProfile();
});

// Home Data Providers (Live streams from Cloud Firestore with graceful fallback)
final categoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  return ref.watch(packageRepositoryProvider).watchCategories();
});

final featuredPackagesProvider = StreamProvider<List<PackageModel>>((ref) {
  return ref.watch(packageRepositoryProvider).watchFeaturedPackages();
});

final advertisementsProvider = StreamProvider<List<AdvertisementModel>>((ref) {
  return ref.watch(packageRepositoryProvider).watchAdvertisements();
});

final homeConfigProvider = StreamProvider<HomeConfigModel>((ref) {
  return ref.watch(packageRepositoryProvider).watchHomeConfig();
});

final vehiclesProvider = StreamProvider<List<VehicleModel>>((ref) {
  return ref.watch(packageRepositoryProvider).watchVehicles();
});

final hotelsProvider = StreamProvider<List<HotelModel>>((ref) {
  return ref.watch(packageRepositoryProvider).watchHotels();
});

final tripDatesByPackageProvider =
    StreamProvider.family<List<TripDateModel>, int>((ref, packageId) {
  return ref.watch(packageRepositoryProvider).watchTripDates(packageId);
});

final tripDateStreamProvider =
    StreamProvider.family<TripDateModel?, int>((ref, tripDateId) {
  return ref.watch(packageRepositoryProvider).watchTripDate(tripDateId);
});

final subcategoriesProvider =
    StreamProvider.family<List<SubcategoryModel>, int>((ref, categoryId) {
  return ref.watch(packageRepositoryProvider).watchSubcategories(categoryId);
});

final packagesBySubcategoryProvider =
    StreamProvider.family<List<PackageModel>, int>((ref, subcategoryId) {
  return ref
      .watch(packageRepositoryProvider)
      .watchPackagesBySubcategory(subcategoryId);
});

final packagesByCategoryProvider =
    StreamProvider.family<List<PackageModel>, int>((ref, categoryId) {
  return ref
      .watch(packageRepositoryProvider)
      .watchPackagesByCategory(categoryId);
});

// Bookings List Notifier (automatically resets & reloads when active user changes)
class MyBookingsNotifier extends StateNotifier<AsyncValue<List<BookingModel>>> {
  final BookingRepository _repo;
  final String? _activeUid;

  MyBookingsNotifier(this._repo, {required String? activeUid})
      : _activeUid = activeUid,
        super(
          activeUid == null || activeUid.isEmpty
              ? const AsyncValue.data([])
              : const AsyncValue.loading(),
        ) {
    if (_activeUid != null && _activeUid.isNotEmpty) {
      loadBookings();
    }
  }

  Future<void> loadBookings() async {
    if (_activeUid == null || _activeUid.isEmpty) {
      if (mounted) state = const AsyncValue.data([]);
      return;
    }
    if (mounted) state = const AsyncValue.loading();
    try {
      final list = await _repo.getMyBookings();
      if (!mounted) return;
      state = AsyncValue.data(list);
    } catch (e, st) {
      if (!mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> cancelBooking(int bookingId) async {
    final success = await _repo.cancelBooking(bookingId);
    if (success && mounted) {
      await loadBookings();
    }
    return success;
  }
}

final myBookingsProvider =
    StateNotifierProvider<MyBookingsNotifier, AsyncValue<List<BookingModel>>>((ref) {
  final activeUid = ref.watch(currentAuthUidProvider);
  return MyBookingsNotifier(
    ref.watch(bookingRepositoryProvider),
    activeUid: activeUid,
  );
});
