import 'package:flutter_test/flutter_test.dart';
import 'package:trip_booking_mobile/data/models/advertisement_model.dart';
import 'package:trip_booking_mobile/data/models/booking_model.dart';
import 'package:trip_booking_mobile/data/models/car_price_model.dart';
import 'package:trip_booking_mobile/data/models/category_model.dart';
import 'package:trip_booking_mobile/data/models/home_config_model.dart';
import 'package:trip_booking_mobile/data/models/package_model.dart';
import 'package:trip_booking_mobile/data/models/subcategory_model.dart';
import 'package:trip_booking_mobile/data/models/trip_date_model.dart';
import 'package:trip_booking_mobile/data/repositories/auth_repository.dart';
import 'package:trip_booking_mobile/presentation/screens/booking/booking_screen.dart';

void main() {
  group('Firestore document parsing', () {
    test('CategoryModel parses numeric id or falls back to Firestore docId', () {
      final fromFields = CategoryModel.fromJson({'id': 3, 'name': 'Beach Relax Tours'});
      expect(fromFields.id, 3);
      expect(fromFields.name, 'Beach Relax Tours');

      final fromDocId = CategoryModel.fromJson({'name': 'Island Tours'}, docId: '5');
      expect(fromDocId.id, 5);
      expect(fromDocId.name, 'Island Tours');
    });

    test('PackageModel parses snake_case and camelCase Firestore documents', () {
      final snakeDoc = PackageModel.fromJson(
        {
          'name': 'Bagan Explorer',
          'category_id': 1,
          'subcategory_id': 14,
          'price': 300000,
          'picture1': 'popa.jpg',
          'detail': '3 Nights & 4 Days',
          'no_of_days': 4,
          'is_popular': true,
        },
        docId: '14',
      );
      expect(snakeDoc.id, 14);
      expect(snakeDoc.categoryId, 1);
      expect(snakeDoc.subcategoryId, 14);
      expect(snakeDoc.noOfDays, 4);
      expect(snakeDoc.isPopular, isTrue);

      final camelDoc = PackageModel.fromJson(
        {
          'id': '25',
          'name': 'Ngwe Saung Beach',
          'categoryId': '3',
          'subcategoryId': '21',
          'price': '100000',
          'detail': 'Beach trip',
          'noOfDays': '2',
          'categoryName': 'Beach Relax Tours',
          'isPopular': 'true',
        },
      );
      expect(camelDoc.id, 25);
      expect(camelDoc.categoryId, 3);
      expect(camelDoc.subcategoryId, 21);
      expect(camelDoc.price, 100000);
      expect(camelDoc.noOfDays, 2);
      expect(camelDoc.categoryName, 'Beach Relax Tours');
      expect(camelDoc.isPopular, isTrue);
    });

    test('AdvertisementModel parses snake_case, camelCase, and optional vendor linkUrl', () {
      final ad = AdvertisementModel.fromJson(
        {
          'title': 'Royal-D Energy Drink',
          'companyName': 'Royal-D',
          'picture': 'Royal D upd.png',
          'link_url': 'www.royal-d.com/promo',
        },
        docId: '15',
      );
      expect(ad.id, 15);
      expect(ad.title, 'Royal-D Energy Drink');
      expect(ad.companyName, 'Royal-D');
      expect(ad.picture, 'Royal D upd.png');
      expect(ad.hasLink, isTrue);
      expect(ad.resolvedLinkUri.toString(), 'https://www.royal-d.com/promo');
      expect(ad.toJson()['link_url'], 'www.royal-d.com/promo');

      final adWithoutLink = ad.copyWith(clearLinkUrl: true);
      expect(adWithoutLink.hasLink, isFalse);
      expect(adWithoutLink.resolvedLinkUri, isNull);
    });

    test('SubcategoryModel parses snake_case and camelCase Firestore docs', () {
      final sub = SubcategoryModel.fromJson(
        {
          'name': 'Beach Relax Tours in Rakhine State',
          'categoryId': '3',
          'picture': 'Ngapali.jpg',
          'detail': 'Rakhine State',
        },
        docId: '22',
      );
      expect(sub.id, 22);
      expect(sub.categoryId, 3);
      expect(sub.picture, 'Ngapali.jpg');
    });

    test('CarPriceModel and TripDateModel parse Firestore docs cleanly', () {
      final car = CarPriceModel.fromJson(
        {
          'package_id': 14,
          'car1_price': 600000,
          'car2_price': '1500000',
          'car3Price': 2500000,
        },
        docId: '3',
      );
      expect(car.id, 3);
      expect(car.packageId, 14);
      expect(car.car1Price, 600000);
      expect(car.car2Price, 1500000);
      expect(car.car3Price, 2500000);

      final tripDate = TripDateModel.fromJson(
        {
          'subcategoryId': '25',
          'packageId': '29',
          'departureDate': '2026-12-20',
        },
        docId: '33',
      );
      expect(tripDate.id, 33);
      expect(tripDate.subcategoryId, 25);
      expect(tripDate.packageId, 29);
      expect(tripDate.departureDate, '2026-12-20');
    });

    test('AuthRepository.hasAdminRole detects admin role accurately', () {
      expect(
        AuthRepository.hasAdminRole({'uid': 'abc', 'email': 'admin@tbp.com.mm', 'role': 'admin'}),
        isTrue,
      );
      expect(AuthRepository.hasAdminRole({'role': ' ADMIN '}), isTrue);
      expect(AuthRepository.hasAdminRole({'role': 'tourist'}), isFalse);
      expect(AuthRepository.hasAdminRole({'email': 'admin@tbp.com.mm'}), isFalse);
      expect(AuthRepository.hasAdminRole(null), isFalse);
    });

    test('BookingModel parses Firestore documents with docId fallback', () {
      final booking = BookingModel.fromJson(
        {
          'user_id': 'firebase-uid-123',
          'name': 'Ko Min',
          'email': 'komin@example.com',
          'phone': '0912345678',
          'package_id': '14',
          'package_name': 'Bagan Explorer',
          'price': 300000,
          'quantity': '2',
          'car_price': 600000,
          'total_price': 1200000,
          'departure_date': '2026-12-10',
          'arrival_date': '2026-12-14',
          'booking_date': '2026-11-30 23:00:00',
          'status': 0,
          'payment_method': 'KBZPay',
          'payment_slip_url': 'slip_55.jpg',
          'terms_accepted': true,
        },
        docId: '55',
      );
      expect(booking.id, 55);
      expect(booking.userId, 'firebase-uid-123');
      expect(booking.packageId, 14);
      expect(booking.quantity, 2);
      expect(booking.totalPrice, 1200000);
      expect(booking.isPending, isTrue);
      expect(booking.paymentMethod, 'KBZPay');
      expect(booking.hasPaymentSlip, isTrue);
      expect(booking.termsAccepted, isTrue);
      expect(booking.toJson()['id'], 55);
      expect(booking.toJson()['booking_date'], '2026-11-30 23:00:00');
      expect(booking.toJson()['payment_method'], 'KBZPay');
      expect(booking.toJson()['payment_slip_url'], 'slip_55.jpg');
      expect(booking.toJson()['terms_accepted'], isTrue);
    });

    test('BookingScreen enforces regular/vehicle tourist limits and Family Tour +3 days lead time', () {
      expect(BookingScreen.maxTourists, 5);
      expect(BookingScreen.proboxMaxTourists, 4);
      expect(BookingScreen.hiaceMaxTourists, 8);
      expect(BookingScreen.coachMaxTourists, 25);
      expect(BookingScreen.familyTourMinLeadDays, 3);
      expect(
        BookingScreen.earliestFamilyDepartureDate(DateTime(2026, 12, 2, 22, 55)),
        DateTime(2026, 12, 5),
      );
    });

    test('HomeConfigModel parses section visibility and Hero slides cleanly', () {
      final defaults = HomeConfigModel.defaults();
      expect(defaults.showWelcomeBanner, isTrue);
      expect(defaults.showHeroSection, isTrue);
      expect(defaults.showCategoriesSection, isTrue);
      expect(defaults.showPopularPackagesSection, isTrue);
      expect(defaults.showSponsorsSection, isTrue);
      expect(defaults.heroSlides.length, 5);

      final parsed = HomeConfigModel.fromJson({
        'show_welcome_banner': false,
        'welcome_title': 'EXPLORE MYANMAR',
        'welcome_subtitle': 'Trusted local tour agency',
        'show_hero_section': true,
        'hero_section_title': 'Top Highlights',
        'show_categories_section': true,
        'show_popular_packages_section': false,
        'show_sponsors_section': true,
        'show_footer_section': true,
        'app_version': '1.2.0',
        'developed_by': 'Trip Booking Team',
        'hero_slides': [
          {
            'id': 'h1',
            'image_path': 'https://res.cloudinary.com/dq4rwikpu/image/upload/v1/trip-booking-platform/packages/hero.jpg',
            'tag': 'Summer Special',
            'title': 'NGAPALI PARADISE',
            'subtitle': 'Crystal clear beaches and luxury resorts',
          },
        ],
      });

      expect(parsed.showWelcomeBanner, isFalse);
      expect(parsed.welcomeTitle, 'EXPLORE MYANMAR');
      expect(parsed.heroSectionTitle, 'Top Highlights');
      expect(parsed.showPopularPackagesSection, isFalse);
      expect(parsed.heroSlides.length, 1);
      expect(parsed.heroSlides.first.isNetworkImage, isTrue);
      expect(parsed.heroSlides.first.title, 'NGAPALI PARADISE');
      expect(parsed.toJson()['show_welcome_banner'], isFalse);
      expect(parsed.toJson()['app_version'], '1.2.0');
    });
  });
}
