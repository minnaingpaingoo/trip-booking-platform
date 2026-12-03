import '../services/cloudinary_storage_service.dart';

class VehicleModel {
  static const String typePrivateCar = 'private_car';
  static const String typeVan = 'van';
  static const String typeExpress = 'express';

  static const String layoutNone = 'none';
  static const String layout2Plus1 = '2+1';
  static const String layout2Plus2 = '2+2';

  final int id;
  final String name;
  final String vehicleType; // 'private_car' | 'van' | 'express'
  final int seatCapacity;
  final String seatLayout; // 'none' | '2+1' | '2+2'
  final int seatRows;
  final bool hasBackRowBench;
  final List<String> blockedSeats;
  final List<String> amenities;
  final String? picture;
  final int defaultCharterPrice;
  final bool isActive;

  const VehicleModel({
    required this.id,
    required this.name,
    required this.vehicleType,
    required this.seatCapacity,
    this.seatLayout = layoutNone,
    this.seatRows = 0,
    this.hasBackRowBench = false,
    this.blockedSeats = const [],
    this.amenities = const [],
    this.picture,
    this.defaultCharterPrice = 0,
    this.isActive = true,
  });

  bool get isExpress => vehicleType.trim().toLowerCase() == typeExpress;

  bool get supportsSeatSelection =>
      isExpress &&
      (seatLayout == layout2Plus1 || seatLayout == layout2Plus2) &&
      seatRows > 0;

  String get typeLabel {
    switch (vehicleType.trim().toLowerCase()) {
      case typeExpress:
        return 'Express Coach';
      case typeVan:
        return 'Van / Combi';
      default:
        return 'Private Car';
    }
  }

  String? get pictureUrl => CloudinaryStorageService.resolveImageUrl(
        picture,
        folder: CloudinaryStorageService.vehiclesFolder,
      );

  /// Generates a 2D seat layout grid where `null` represents the center aisle.
  ///
  /// - `2+1`: `[rowA, rowB, null, rowC]` (last row becomes `[A, B, M, C]` if [hasBackRowBench])
  /// - `2+2`: `[rowA, rowB, null, rowC, rowD]` (last row becomes `[A, B, M, C, D]` if [hasBackRowBench])
  static List<List<String?>> buildSeatGrid({
    required String? seatLayout,
    required int seatRows,
    bool hasBackRowBench = false,
  }) {
    if (seatRows <= 0) return const [];
    final normalized = (seatLayout ?? '').trim();
    if (normalized != layout2Plus1 && normalized != layout2Plus2) {
      return const [];
    }

    final rows = <List<String?>>[];
    for (int r = 1; r <= seatRows; r++) {
      final isBackBench = hasBackRowBench && r == seatRows;
      if (normalized == layout2Plus1) {
        rows.add([
          '${r}A',
          '${r}B',
          isBackBench ? '${r}M' : null,
          '${r}C',
        ]);
      } else {
        rows.add([
          '${r}A',
          '${r}B',
          isBackBench ? '${r}M' : null,
          '${r}C',
          '${r}D',
        ]);
      }
    }
    return rows;
  }

  List<List<String?>> generateSeatGrid() {
    if (!supportsSeatSelection) return const [];
    return buildSeatGrid(
      seatLayout: seatLayout,
      seatRows: seatRows,
      hasBackRowBench: hasBackRowBench,
    );
  }

  List<String> get allSeatCodes {
    final grid = generateSeatGrid();
    return grid.expand((row) => row).whereType<String>().toList();
  }

  int get computedSeatCapacity =>
      supportsSeatSelection ? allSeatCodes.length : seatCapacity;

  int get bookableSeatCount {
    if (!supportsSeatSelection) return seatCapacity;
    final blocked = blockedSeats.toSet();
    return allSeatCodes.where((code) => !blocked.contains(code)).length;
  }

  static List<VehicleModel> defaultFleet() {
    return const [
      VehicleModel(
        id: 1,
        name: 'Probox / Sedan',
        vehicleType: typePrivateCar,
        seatCapacity: 4,
        seatLayout: layoutNone,
        seatRows: 0,
        amenities: ['AC', 'Private Driver', 'Luggage Space'],
        defaultCharterPrice: 350000,
      ),
      VehicleModel(
        id: 2,
        name: 'Toyota HiAce / Combi',
        vehicleType: typeVan,
        seatCapacity: 8,
        seatLayout: layoutNone,
        seatRows: 0,
        amenities: ['AC', 'Recliner Seats', 'Private Driver'],
        defaultCharterPrice: 700000,
      ),
      VehicleModel(
        id: 3,
        name: 'Scania VIP 2+1 Express',
        vehicleType: typeExpress,
        seatCapacity: 27,
        seatLayout: layout2Plus1,
        seatRows: 9,
        hasBackRowBench: false,
        blockedSeats: ['1A'],
        amenities: ['AC', 'VIP Recliner', 'USB Port', 'Blanket', 'Water'],
        defaultCharterPrice: 1800000,
      ),
      VehicleModel(
        id: 4,
        name: 'Yutong Standard 2+2 Express',
        vehicleType: typeExpress,
        seatCapacity: 45,
        seatLayout: layout2Plus2,
        seatRows: 11,
        hasBackRowBench: true,
        blockedSeats: ['1A'],
        amenities: ['AC', 'Recliner', 'Overhead Rack', 'Water'],
        defaultCharterPrice: 2200000,
      ),
      VehicleModel(
        id: 5,
        name: 'Mini Express Coach (25 Seats)',
        vehicleType: typeExpress,
        seatCapacity: 25,
        seatLayout: layout2Plus2,
        seatRows: 6,
        hasBackRowBench: true,
        blockedSeats: [],
        amenities: ['AC', 'Recliner', 'Luggage Compartment'],
        defaultCharterPrice: 1500000,
      ),
    ];
  }

  VehicleModel copyWith({
    int? id,
    String? name,
    String? vehicleType,
    int? seatCapacity,
    String? seatLayout,
    int? seatRows,
    bool? hasBackRowBench,
    List<String>? blockedSeats,
    List<String>? amenities,
    String? picture,
    bool clearPicture = false,
    int? defaultCharterPrice,
    bool? isActive,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      name: name ?? this.name,
      vehicleType: vehicleType ?? this.vehicleType,
      seatCapacity: seatCapacity ?? this.seatCapacity,
      seatLayout: seatLayout ?? this.seatLayout,
      seatRows: seatRows ?? this.seatRows,
      hasBackRowBench: hasBackRowBench ?? this.hasBackRowBench,
      blockedSeats: blockedSeats ?? this.blockedSeats,
      amenities: amenities ?? this.amenities,
      picture: clearPicture ? null : (picture ?? this.picture),
      defaultCharterPrice: defaultCharterPrice ?? this.defaultCharterPrice,
      isActive: isActive ?? this.isActive,
    );
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static bool _parseBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == '1' || lower == 'yes') return true;
      if (lower == 'false' || lower == '0' || lower == 'no') return false;
    }
    return fallback;
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is List) {
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory VehicleModel.fromJson(Map<String, dynamic> json, {String? docId}) {
    final parsedId = _parseInt(json['id']);
    final type = (json['vehicle_type'] ?? json['vehicleType'] ?? typePrivateCar)
        .toString()
        .trim();
    final layout = (json['seat_layout'] ?? json['seatLayout'] ?? layoutNone)
        .toString()
        .trim();
    final rows = _parseInt(json['seat_rows'] ?? json['seatRows']);
    final backBench = _parseBool(
      json['has_back_row_bench'] ?? json['hasBackRowBench'],
      fallback: false,
    );
    final rawCapacity =
        _parseInt(json['seat_capacity'] ?? json['seatCapacity']);
    final computedGridCount =
        buildSeatGrid(seatLayout: layout, seatRows: rows, hasBackRowBench: backBench)
            .expand((r) => r)
            .whereType<String>()
            .length;
    final rawPicture = json['picture']?.toString().trim();

    return VehicleModel(
      id: parsedId != 0 ? parsedId : _parseInt(docId),
      name: (json['name'] ?? '').toString().trim(),
      vehicleType: type.isEmpty ? typePrivateCar : type,
      seatCapacity: rawCapacity > 0
          ? rawCapacity
          : (computedGridCount > 0 ? computedGridCount : 4),
      seatLayout: layout.isEmpty ? layoutNone : layout,
      seatRows: rows,
      hasBackRowBench: backBench,
      blockedSeats:
          _parseStringList(json['blocked_seats'] ?? json['blockedSeats']),
      amenities: _parseStringList(json['amenities']),
      picture: (rawPicture != null && rawPicture.isNotEmpty) ? rawPicture : null,
      defaultCharterPrice: _parseInt(
        json['default_charter_price'] ??
            json['defaultCharterPrice'] ??
            json['default_price'],
      ),
      isActive: _parseBool(
        json['is_active'] ?? json['isActive'],
        fallback: true,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'vehicle_type': vehicleType,
      'seat_capacity': computedSeatCapacity,
      'seat_layout': seatLayout,
      'seat_rows': seatRows,
      'has_back_row_bench': hasBackRowBench,
      'blocked_seats': blockedSeats,
      'amenities': amenities,
      'picture': picture,
      'default_charter_price': defaultCharterPrice,
      'is_active': isActive,
    };
  }
}
