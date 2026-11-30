import 'package:flutter_test/flutter_test.dart';
import 'package:trip_booking_mobile/data/models/advertisement_model.dart';
import 'package:trip_booking_mobile/data/models/booking_model.dart';
import 'package:trip_booking_mobile/data/models/package_model.dart';
import 'package:trip_booking_mobile/data/models/subcategory_model.dart';
import 'package:trip_booking_mobile/data/services/firebase_storage_service.dart';

void main() {
  const bucket = FirebaseStorageService.storageBucket;

  group('FirebaseStorageService.resolveImageUrl', () {
    test('resolves bare package filename to Firebase Storage media URL', () {
      final url = FirebaseStorageService.resolveImageUrl(
        'ngwe saung2.jpg',
        folder: FirebaseStorageService.packagesFolder,
      );

      expect(
        url,
        'https://firebasestorage.googleapis.com/v0/b/$bucket/o/packages%2Fngwe%20saung2.jpg?alt=media',
      );
    });

    test('does not duplicate folder prefix when already present', () {
      final url = FirebaseStorageService.resolveImageUrl(
        'packages/popa.jpg',
        folder: FirebaseStorageService.packagesFolder,
      );

      expect(
        url,
        'https://firebasestorage.googleapis.com/v0/b/$bucket/o/packages%2Fpopa.jpg?alt=media',
      );
    });

    test('preserves full Firebase Storage download URLs as-is', () {
      const fullUrl =
          'https://firebasestorage.googleapis.com/v0/b/trip-booking-platform-ddb2b.firebasestorage.app/o/packages%2Fpkg1_123.jpg?alt=media&token=abc-123';
      expect(FirebaseStorageService.resolveImageUrl(fullUrl), fullUrl);
    });

    test('preserves external HTTPS URLs as-is', () {
      const externalUrl = 'https://cdn.example.com/images/bagan.jpg';
      expect(FirebaseStorageService.resolveImageUrl(externalUrl), externalUrl);
    });

    test('returns null for null or blank inputs', () {
      expect(FirebaseStorageService.resolveImageUrl(null), isNull);
      expect(FirebaseStorageService.resolveImageUrl('   '), isNull);
    });
  });

  group('Model URL getters', () {
    test('PackageModel resolves picture1/2/3 to packages folder', () {
      final pkg = PackageModel(
        id: 1,
        name: 'Bagan',
        categoryId: 1,
        subcategoryId: 14,
        price: 300000,
        picture1: 'popa.jpg',
        picture2: 'Bagan2.jpg',
        detail: 'Test',
        noOfDays: 3,
      );

      expect(
        pkg.pictureUrl,
        'https://firebasestorage.googleapis.com/v0/b/$bucket/o/packages%2Fpopa.jpg?alt=media',
      );
      expect(
        pkg.picture2Url,
        'https://firebasestorage.googleapis.com/v0/b/$bucket/o/packages%2FBagan2.jpg?alt=media',
      );
      expect(pkg.picture3Url, isNull);
    });

    test('SubcategoryModel resolves picture to packages folder', () {
      final sub = SubcategoryModel(
        id: 11,
        name: 'Kachin',
        categoryId: 1,
        picture: 'Kachin.jpg',
      );

      expect(
        sub.pictureUrl,
        'https://firebasestorage.googleapis.com/v0/b/$bucket/o/packages%2FKachin.jpg?alt=media',
      );
    });

    test('AdvertisementModel resolves picture to advertisements folder', () {
      final ad = AdvertisementModel(
        id: 11,
        title: 'Promo',
        companyName: 'Brand',
        picture: 'cocacola upd.jpg',
      );

      expect(
        ad.pictureUrl,
        'https://firebasestorage.googleapis.com/v0/b/$bucket/o/advertisements%2Fcocacola%20upd.jpg?alt=media',
      );
    });

    test('BookingModel resolves signatureUrl to signatures folder', () {
      final booking = BookingModel(
        id: 10,
        name: 'Alice',
        email: 'a@b.com',
        phone: '09123',
        packageId: 14,
        packageName: 'Bagan',
        price: 300000,
        quantity: 1,
        totalPrice: 300000,
        departureDate: '2026-12-01',
        arrivalDate: '2026-12-04',
        bookingDate: '2026-11-30',
        signatureUrl: 'sign_10.png',
      );

      expect(
        booking.resolvedSignatureUrl,
        'https://firebasestorage.googleapis.com/v0/b/$bucket/o/signatures%2Fsign_10.png?alt=media',
      );
    });
  });
}
