import 'package:flutter_test/flutter_test.dart';
import 'package:trip_booking_mobile/data/models/booking_model.dart';
import 'package:trip_booking_mobile/data/models/hotel_model.dart';
import 'package:trip_booking_mobile/data/models/package_model.dart';
import 'package:trip_booking_mobile/data/models/trip_date_model.dart';
import 'package:trip_booking_mobile/data/models/vehicle_model.dart';
import 'package:trip_booking_mobile/data/repositories/booking_repository.dart';
import 'package:trip_booking_mobile/data/repositories/package_repository.dart';
import 'package:trip_booking_mobile/presentation/screens/booking/booking_screen.dart';

void main() {
  group('VehicleModel & Express seat layouts', () {
    test('generates accurate 2+1 VIP, 2+2 Standard 45-seat, and 25-seat grids', () {
      const vip27 = VehicleModel(
        id: 3,
        name: 'Scania VIP 2+1 Express',
        vehicleType: VehicleModel.typeExpress,
        seatCapacity: 27,
        seatLayout: VehicleModel.layout2Plus1,
        seatRows: 9,
        hasBackRowBench: false,
        blockedSeats: ['1A'],
      );
      expect(vip27.supportsSeatSelection, isTrue);
      expect(vip27.computedSeatCapacity, 27);
      expect(vip27.bookableSeatCount, 26);
      expect(vip27.generateSeatGrid().first, ['1A', '1B', null, '1C']);

      const bus45 = VehicleModel(
        id: 4,
        name: 'Yutong Standard 2+2 Express',
        vehicleType: VehicleModel.typeExpress,
        seatCapacity: 45,
        seatLayout: VehicleModel.layout2Plus2,
        seatRows: 11,
        hasBackRowBench: true,
      );
      expect(bus45.computedSeatCapacity, 45);
      expect(bus45.generateSeatGrid().first, ['1A', '1B', null, '1C', '1D']);
      expect(bus45.generateSeatGrid().last, ['11A', '11B', '11M', '11C', '11D']);

      const mini25 = VehicleModel(
        id: 5,
        name: 'Mini Express Coach',
        vehicleType: VehicleModel.typeExpress,
        seatCapacity: 25,
        seatLayout: VehicleModel.layout2Plus2,
        seatRows: 6,
        hasBackRowBench: true,
      );
      expect(mini25.computedSeatCapacity, 25);

      const probox = VehicleModel(
        id: 1,
        name: 'Probox / Sedan',
        vehicleType: VehicleModel.typePrivateCar,
        seatCapacity: 4,
      );
      expect(probox.supportsSeatSelection, isFalse);
      expect(probox.generateSeatGrid(), isEmpty);
    });

    test('VehicleModel roundtrips JSON and resolves Cloudinary vehicles folder', () {
      final parsed = VehicleModel.fromJson({
        'name': 'VIP Express',
        'vehicle_type': 'express',
        'seat_layout': '2+1',
        'seat_rows': 9,
        'blocked_seats': ['1A'],
        'amenities': ['AC', 'USB'],
        'picture': 'scania.jpg',
        'is_active': true,
      }, docId: '7');

      expect(parsed.id, 7);
      expect(parsed.computedSeatCapacity, 27);
      expect(parsed.pictureUrl, contains('/trip-booking-platform/vehicles/scania.jpg'));
      expect(parsed.toJson()['seat_capacity'], 27);
    });
  });

  group('TripDateModel & Express seat locking', () {
    test('computes live seat occupancy and detects concurrent conflicts', () {
      final tripDate = TripDateModel.fromJson({
        'package_id': 25,
        'departure_date': '2026-12-20',
        'vehicle_id': 3,
        'vehicle_name': 'Scania VIP 2+1 Express',
        'seat_layout': '2+1',
        'seat_rows': 9,
        'blocked_seats': ['1A'],
        'booked_seats': {'1B': 101, '2A': 102, '2B': 102},
      }, docId: '40');

      expect(tripDate.hasExpressSeatMap, isTrue);
      expect(tripDate.totalBookableSeats, 26);
      expect(tripDate.bookedSeatCount, 3);
      expect(tripDate.availableSeatCount, 23);
      expect(tripDate.isSeatBlocked('1A'), isTrue);
      expect(tripDate.isSeatBooked('2A'), isTrue);
      expect(tripDate.isSeatAvailable('2C'), isTrue);

      final conflicts = BookingRepository.findConflictingSeats(
        requestedSeats: ['2A', '2C', '1A'],
        bookedSeats: tripDate.bookedSeats,
        blockedSeats: tripDate.blockedSeats,
      );
      expect(conflicts, ['2A', '1A']);

      final clean = BookingRepository.findConflictingSeats(
        requestedSeats: ['3A', '3B'],
        bookedSeats: tripDate.bookedSeats,
        blockedSeats: tripDate.blockedSeats,
      );
      expect(clean, isEmpty);
    });
  });

  group('HotelModel, Package filtering & Booking total pricing', () {
    test('calculates per-person hotel upgrade pricing and sorts default hotel first', () {
      final hotels = [
        const HotelModel(
          id: 1,
          name: 'Aureum Palace Luxury',
          subcategoryId: 14,
          location: 'Old Bagan',
          starRating: 5,
          roomType: 'Deluxe Villa',
          extraPrice: 80000,
          picture1: 'aureum.jpg',
        ),
        const HotelModel(
          id: 2,
          name: 'Bagan Standard Hotel',
          subcategoryId: 14,
          location: 'Nyaung-U',
          starRating: 3,
          roomType: 'Standard Twin',
          extraPrice: 0,
        ),
        const HotelModel(
          id: 3,
          name: 'Hidden Hotel',
          subcategoryId: 14,
          location: 'Bagan',
          starRating: 4,
          roomType: 'Suite',
          extraPrice: 40000,
          isActive: false,
        ),
      ];

      expect(hotels[0].pictureUrl, contains('/trip-booking-platform/hotels/aureum.jpg'));
      expect(hotels[0].totalUpgradePrice(3), 240000);
      expect(hotels[1].isIncluded, isTrue);
      expect(hotels[1].totalUpgradePrice(3), 0);

      final pkg = PackageModel(
        id: 14,
        name: 'Bagan Explorer',
        categoryId: 1,
        subcategoryId: 14,
        price: 300000,
        detail: 'Bagan tour',
        noOfDays: 4,
        hotelIds: const [1, 2, 3],
        defaultHotelId: 2,
      );

      final filtered = PackageRepository.filterHotelsForPackage(hotels, pkg);
      expect(filtered.map((h) => h.id).toList(), [2, 1]);

      // Total = (300,000 * 3) + 600,000 vehicle + (80,000 * 3) hotel upgrade = 1,740,000
      expect(
        BookingScreen.calculateTotalPrice(
          packagePrice: 300000,
          touristCount: 3,
          vehiclePrice: 600000,
          hotelExtraPricePerPerson: 80000,
        ),
        1740000,
      );
    });

    test('BookingModel serializes Express seats and selected hotel cleanly', () {
      final booking = BookingModel.fromJson({
        'name': 'Su Su',
        'email': 'susu@example.com',
        'phone': '09111222333',
        'package_id': 25,
        'package_name': 'Ngwe Saung Relax',
        'price': 100000,
        'quantity': 2,
        'total_price': 300000,
        'departure_date': '2026-12-20',
        'arrival_date': '2026-12-21',
        'booking_date': '2026-12-03 00:00:00',
        'vehicle_id': 3,
        'vehicle_name': 'Scania VIP 2+1 Express',
        'trip_date_id': 40,
        'selected_seats': ['3A', '3B'],
        'hotel_id': 1,
        'hotel_name': 'Eskala Resort',
        'hotel_room_type': 'Deluxe Sea View',
        'hotel_extra_price_per_person': 50000,
        'hotel_price': 100000,
      }, docId: '88');

      expect(booking.id, 88);
      expect(booking.hasSelectedSeats, isTrue);
      expect(booking.formattedSeats, '3A, 3B');
      expect(booking.hasHotel, isTrue);
      expect(booking.hotelName, 'Eskala Resort');
      expect(booking.hotelPrice, 100000);
      expect(booking.toJson()['selected_seats'], ['3A', '3B']);
      expect(booking.toJson()['hotel_id'], 1);
    });
  });
}
