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

  AuthNotifier(this._repo) : super(_repo.isAuthenticated) {
    _repo.authStateChanges?.listen((_) {
      state = _repo.isAuthenticated;
    });
  }

  Future<void> signIn(String email, String password) async {
    await _repo.signIn(email: email, password: password);
    state = _repo.isAuthenticated;
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    await _repo.signUp(email: email, password: password, name: name, phone: phone);
    state = _repo.isAuthenticated;
  }

  Future<void> updateProfile({String? name, String? phone}) async {
    await _repo.updateProfile(name: name, phone: phone);
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = false;
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, bool>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});

final userProfileVersionProvider = StateProvider<int>((ref) => 0);

final userProfileProvider = Provider<Map<String, dynamic>>((ref) {
  ref.watch(authNotifierProvider);
  ref.watch(userProfileVersionProvider);
  return ref.watch(authRepositoryProvider).getUserProfile();
});

// Home Data Providers
final categoriesProvider = FutureProvider<List<CategoryModel>>((ref) async {
  return ref.watch(packageRepositoryProvider).getCategories();
});

final featuredPackagesProvider = FutureProvider<List<PackageModel>>((ref) async {
  return ref.watch(packageRepositoryProvider).getFeaturedPackages();
});

final advertisementsProvider = FutureProvider<List<AdvertisementModel>>((ref) async {
  return ref.watch(packageRepositoryProvider).getAdvertisements();
});

final subcategoriesProvider =
    FutureProvider.family<List<SubcategoryModel>, int>((ref, categoryId) async {
  return ref.watch(packageRepositoryProvider).getSubcategories(categoryId);
});

final packagesBySubcategoryProvider =
    FutureProvider.family<List<PackageModel>, int>((ref, subcategoryId) async {
  return ref.watch(packageRepositoryProvider).getPackagesBySubcategory(subcategoryId);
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
