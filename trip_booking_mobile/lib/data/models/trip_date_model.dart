import 'vehicle_model.dart';

class TripDateModel {
  final int id;
  final int? subcategoryId;
  final int packageId;
  final String departureDate; // YYYY-MM-DD

  // Optional Express Coach & Live Seat Map configuration
  final int? vehicleId;
  final String? vehicleName;
  final String? seatLayout; // '2+1' | '2+2' | 'none'
  final int? seatRows;
  final bool hasBackRowBench;
  final int? seatCapacity;

  /// Maps seat code (e.g. '2A') -> bookingId (or -1 if manually blocked by Admin)
  final Map<String, int> bookedSeats;

  /// Seats blocked for Tour Guide / Driver / Maintenance (e.g. ['1A'])
  final List<String> blockedSeats;

  TripDateModel({
    required this.id,
    this.subcategoryId,
    required this.packageId,
    required this.departureDate,
    this.vehicleId,
    this.vehicleName,
    this.seatLayout,
    this.seatRows,
    this.hasBackRowBench = false,
    this.seatCapacity,
    this.bookedSeats = const {},
    this.blockedSeats = const [],
  });

  bool get hasExpressSeatMap =>
      (seatLayout == VehicleModel.layout2Plus1 ||
          seatLayout == VehicleModel.layout2Plus2) &&
      (seatRows ?? 0) > 0;

  List<List<String?>> generateSeatGrid() {
    if (!hasExpressSeatMap) return const [];
    return VehicleModel.buildSeatGrid(
      seatLayout: seatLayout,
      seatRows: seatRows ?? 0,
      hasBackRowBench: hasBackRowBench,
    );
  }

  List<String> get allSeatCodes =>
      generateSeatGrid().expand((row) => row).whereType<String>().toList();

  int get totalBookableSeats {
    if (!hasExpressSeatMap) return seatCapacity ?? 0;
    final blocked = blockedSeats.toSet();
    return allSeatCodes.where((code) => !blocked.contains(code)).length;
  }

  int get bookedSeatCount {
    if (!hasExpressSeatMap) return bookedSeats.length;
    final blocked = blockedSeats.toSet();
    final validCodes = allSeatCodes.toSet();
    return bookedSeats.keys
        .where((code) => validCodes.contains(code) && !blocked.contains(code))
        .length;
  }

  int get availableSeatCount {
    final total = totalBookableSeats;
    if (total <= 0) return 0;
    return (total - bookedSeatCount).clamp(0, total);
  }

  bool isSeatBlocked(String seatCode) => blockedSeats.contains(seatCode);

  bool isSeatBooked(String seatCode) => bookedSeats.containsKey(seatCode);

  bool isSeatAvailable(String seatCode) =>
      !isSeatBlocked(seatCode) && !isSeatBooked(seatCode);

  TripDateModel copyWith({
    int? id,
    int? subcategoryId,
    int? packageId,
    String? departureDate,
    int? vehicleId,
    bool clearVehicle = false,
    String? vehicleName,
    String? seatLayout,
    int? seatRows,
    bool? hasBackRowBench,
    int? seatCapacity,
    Map<String, int>? bookedSeats,
    List<String>? blockedSeats,
  }) {
    return TripDateModel(
      id: id ?? this.id,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      packageId: packageId ?? this.packageId,
      departureDate: departureDate ?? this.departureDate,
      vehicleId: clearVehicle ? null : (vehicleId ?? this.vehicleId),
      vehicleName: clearVehicle ? null : (vehicleName ?? this.vehicleName),
      seatLayout: clearVehicle ? null : (seatLayout ?? this.seatLayout),
      seatRows: clearVehicle ? null : (seatRows ?? this.seatRows),
      hasBackRowBench:
          clearVehicle ? false : (hasBackRowBench ?? this.hasBackRowBench),
      seatCapacity: clearVehicle ? null : (seatCapacity ?? this.seatCapacity),
      bookedSeats: bookedSeats ?? this.bookedSeats,
      blockedSeats: blockedSeats ?? this.blockedSeats,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    final parsed = _parseInt(value);
    return parsed > 0 ? parsed : null;
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      return lower == 'true' || lower == '1' || lower == 'yes';
    }
    return false;
  }

  static String? _parseNullableString(dynamic value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static Map<String, int> _parseBookedSeats(dynamic value) {
    if (value is Map) {
      final result = <String, int>{};
      value.forEach((k, v) {
        final seat = k?.toString().trim() ?? '';
        if (seat.isNotEmpty) {
          result[seat] = _parseInt(v);
        }
      });
      return result;
    }
    return const {};
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is List) {
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
    }
    return const [];
  }

  factory TripDateModel.fromJson(
    Map<String, dynamic> json, {
    String? docId,
  }) {
    final parsedId = _parseInt(json['id']);
    return TripDateModel(
      id: parsedId != 0 ? parsedId : _parseInt(docId),
      subcategoryId: _parseNullableInt(
        json['subcategory_id'] ?? json['subcategoryId'],
      ),
      packageId: _parseInt(json['package_id'] ?? json['packageId']),
      departureDate:
          (json['departure_date'] ?? json['departureDate'])?.toString() ?? '',
      vehicleId: _parseNullableInt(json['vehicle_id'] ?? json['vehicleId']),
      vehicleName:
          _parseNullableString(json['vehicle_name'] ?? json['vehicleName']),
      seatLayout:
          _parseNullableString(json['seat_layout'] ?? json['seatLayout']),
      seatRows: _parseNullableInt(json['seat_rows'] ?? json['seatRows']),
      hasBackRowBench: _parseBool(
        json['has_back_row_bench'] ?? json['hasBackRowBench'],
      ),
      seatCapacity:
          _parseNullableInt(json['seat_capacity'] ?? json['seatCapacity']),
      bookedSeats:
          _parseBookedSeats(json['booked_seats'] ?? json['bookedSeats']),
      blockedSeats:
          _parseStringList(json['blocked_seats'] ?? json['blockedSeats']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subcategory_id': subcategoryId,
      'package_id': packageId,
      'departure_date': departureDate,
      'vehicle_id': vehicleId,
      'vehicle_name': vehicleName,
      'seat_layout': seatLayout,
      'seat_rows': seatRows,
      'has_back_row_bench': hasBackRowBench,
      'seat_capacity': seatCapacity,
      'booked_seats': bookedSeats,
      'blocked_seats': blockedSeats,
    };
  }
}
