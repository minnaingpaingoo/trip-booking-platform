import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/package_repository.dart';
import '../data/repositories/booking_repository.dart';
import '../data/models/category_model.dart';
import '../data/models/package_model.dart';
import '../data/models/advertisement_model.dart';
import '../data/models/subcategory_model.dart';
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

  Future<void> updateProfile({String? name, String? phone}) async {
    await _repo.updateProfile(name: name, phone: phone);
    _ref.read(userProfileVersionProvider.notifier).state++;
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = false;
    _ref.read(userProfileVersionProvider.notifier).state++;
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, bool>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider), ref);
});

final userProfileVersionProvider = StateProvider<int>((ref) => 0);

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

// Bookings List Notifier
class MyBookingsNotifier extends StateNotifier<AsyncValue<List<BookingModel>>> {
  final BookingRepository _repo;

  MyBookingsNotifier(this._repo) : super(const AsyncValue.loading()) {
    loadBookings();
  }

  Future<void> loadBookings() async {
    state = const AsyncValue.loading();
    try {
      final list = await _repo.getMyBookings();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> cancelBooking(int bookingId) async {
    final success = await _repo.cancelBooking(bookingId);
    if (success) {
      await loadBookings();
    }
    return success;
  }
}

final myBookingsProvider =
    StateNotifierProvider<MyBookingsNotifier, AsyncValue<List<BookingModel>>>((ref) {
  return MyBookingsNotifier(ref.watch(bookingRepositoryProvider));
});
