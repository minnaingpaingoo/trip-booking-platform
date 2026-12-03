import 'package:flutter_test/flutter_test.dart';
import 'package:trip_booking_mobile/data/models/advertisement_model.dart';
import 'package:trip_booking_mobile/data/models/booking_model.dart';
import 'package:trip_booking_mobile/data/models/package_model.dart';
import 'package:trip_booking_mobile/data/models/subcategory_model.dart';
import 'package:trip_booking_mobile/data/services/cloudinary_storage_service.dart';

void main() {
  const cloud = CloudinaryStorageService.cloudName;
  const assetFolder = CloudinaryStorageService.assetFolder;

  group('CloudinaryStorageService presets & URL resolution', () {
    test('maps each folder to its dedicated Cloudinary unsigned preset', () {
      expect(
        CloudinaryStorageService.presetForFolder(
          CloudinaryStorageService.packagesFolder,
        ),
        'packages',
      );
      expect(
        CloudinaryStorageService.presetForFolder(
          CloudinaryStorageService.advertisementsFolder,
        ),
        'advertisements',
      );
      expect(
        CloudinaryStorageService.presetForFolder(
          CloudinaryStorageService.paymentSlipsFolder,
        ),
        'payment-receipts',
      );
      expect(
        CloudinaryStorageService.presetForFolder(
          CloudinaryStorageService.hotelsFolder,
        ),
        'hotels',
      );
      expect(
        CloudinaryStorageService.presetForFolder(
          CloudinaryStorageService.vehiclesFolder,
        ),
        'vehicles',
      );
    });

    test('resolves bare package filename to Cloudinary URL', () {
      final url = CloudinaryStorageService.resolveImageUrl(
        'ngwe saung2.jpg',
        folder: CloudinaryStorageService.packagesFolder,
      );

      expect(
        url,
        'https://res.cloudinary.com/$cloud/image/upload/$assetFolder/packages/ngwe%20saung2.jpg',
      );
    });

    test('does not duplicate folder prefix when already present', () {
      final url = CloudinaryStorageService.resolveImageUrl(
        'packages/popa.jpg',
        folder: CloudinaryStorageService.packagesFolder,
      );

      expect(
        url,
        'https://res.cloudinary.com/$cloud/image/upload/$assetFolder/packages/popa.jpg',
      );
    });

    test('preserves full Cloudinary secure_url as-is', () {
      const fullUrl =
          'https://res.cloudinary.com/dq4rwikpu/image/upload/v1796227614/trip-booking-platform/payment_slips/slip_10.jpg';
      expect(CloudinaryStorageService.resolveImageUrl(fullUrl), fullUrl);
    });

    test('preserves external HTTPS URLs as-is', () {
      const externalUrl = 'https://cdn.example.com/images/bagan.jpg';
      expect(
        CloudinaryStorageService.resolveImageUrl(externalUrl),
        externalUrl,
      );
    });

    test('returns null for null or blank inputs', () {
      expect(CloudinaryStorageService.resolveImageUrl(null), isNull);
      expect(CloudinaryStorageService.resolveImageUrl('   '), isNull);
    });
  });

  group('Model URL getters', () {
    test('PackageModel resolves picture1/2/3 to Cloudinary packages folder', () {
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
        'https://res.cloudinary.com/$cloud/image/upload/$assetFolder/packages/popa.jpg',
      );
      expect(
        pkg.picture2Url,
        'https://res.cloudinary.com/$cloud/image/upload/$assetFolder/packages/Bagan2.jpg',
      );
      expect(pkg.picture3Url, isNull);
    });

    test('SubcategoryModel resolves picture to Cloudinary packages folder', () {
      final sub = SubcategoryModel(
        id: 11,
        name: 'Kachin',
        categoryId: 1,
        picture: 'Kachin.jpg',
      );

      expect(
        sub.pictureUrl,
        'https://res.cloudinary.com/$cloud/image/upload/$assetFolder/packages/Kachin.jpg',
      );
    });

    test('AdvertisementModel resolves picture to Cloudinary advertisements folder', () {
      final ad = AdvertisementModel(
        id: 11,
        title: 'Promo',
        companyName: 'Brand',
        picture: 'cocacola upd.jpg',
      );

      expect(
        ad.pictureUrl,
        'https://res.cloudinary.com/$cloud/image/upload/$assetFolder/advertisements/cocacola%20upd.jpg',
      );
    });

    test('BookingModel resolves paymentSlipUrl to Cloudinary payment_slips folder', () {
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
        paymentMethod: 'KBZPay',
        paymentSlipUrl: 'slip_10.jpg',
        termsAccepted: true,
      );

      expect(
        booking.resolvedPaymentSlipUrl,
        'https://res.cloudinary.com/$cloud/image/upload/$assetFolder/payment_slips/slip_10.jpg',
      );
      expect(booking.hasPaymentSlip, isTrue);
    });
  });
}
