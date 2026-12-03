import '../services/cloudinary_storage_service.dart';

class HotelModel {
  final int id;
  final String name;
  final int? subcategoryId;
  final String location;
  final int starRating; // 1..5
  final String roomType;
  final int extraPrice; // Upgrade fee per person in MMK (0 = Included Standard Hotel)
  final List<String> amenities;
  final String? picture1;
  final String? picture2;
  final String description;
  final bool isActive;

  const HotelModel({
    required this.id,
    required this.name,
    this.subcategoryId,
    required this.location,
    this.starRating = 3,
    required this.roomType,
    this.extraPrice = 0,
    this.amenities = const [],
    this.picture1,
    this.picture2,
    this.description = '',
    this.isActive = true,
  });

  bool get isIncluded => extraPrice <= 0;

  /// Per-person hotel upgrade fee multiplied by [touristCount].
  int totalUpgradePrice(int touristCount) {
    if (extraPrice <= 0 || touristCount <= 0) return 0;
    return extraPrice * touristCount;
  }

  String? get pictureUrl => _resolveUrl(picture1 ?? picture2);
  String? get picture2Url => _resolveUrl(picture2);

  List<String> get allPictures {
    final list = <String>[];
    final p1 = _resolveUrl(picture1);
    final p2 = _resolveUrl(picture2);
    if (p1 != null) list.add(p1);
    if (p2 != null && p2 != p1) list.add(p2);
    return list;
  }

  static String? _resolveUrl(String? pic) {
    return CloudinaryStorageService.resolveImageUrl(
      pic,
      folder: CloudinaryStorageService.hotelsFolder,
    );
  }

  HotelModel copyWith({
    int? id,
    String? name,
    int? subcategoryId,
    bool clearSubcategoryId = false,
    String? location,
    int? starRating,
    String? roomType,
    int? extraPrice,
    List<String>? amenities,
    String? picture1,
    bool clearPicture1 = false,
    String? picture2,
    bool clearPicture2 = false,
    String? description,
    bool? isActive,
  }) {
    return HotelModel(
      id: id ?? this.id,
      name: name ?? this.name,
      subcategoryId:
          clearSubcategoryId ? null : (subcategoryId ?? this.subcategoryId),
      location: location ?? this.location,
      starRating: starRating ?? this.starRating,
      roomType: roomType ?? this.roomType,
      extraPrice: extraPrice ?? this.extraPrice,
      amenities: amenities ?? this.amenities,
      picture1: clearPicture1 ? null : (picture1 ?? this.picture1),
      picture2: clearPicture2 ? null : (picture2 ?? this.picture2),
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
    );
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    final parsed = _parseInt(value, fallback: -1);
    return parsed > 0 ? parsed : null;
  }

  static bool _parseBool(dynamic value, {bool fallback = true}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == '1' || lower == 'yes') return true;
      if (lower == 'false' || lower == '0' || lower == 'no') return false;
    }
    return fallback;
  }

  static String? _parseNullableString(dynamic value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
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

  factory HotelModel.fromJson(Map<String, dynamic> json, {String? docId}) {
    final parsedId = _parseInt(json['id']);
    final stars =
        _parseInt(json['star_rating'] ?? json['starRating'], fallback: 3)
            .clamp(1, 5);
    return HotelModel(
      id: parsedId != 0 ? parsedId : _parseInt(docId),
      name: (json['name'] ?? '').toString().trim(),
      subcategoryId:
          _parseNullableInt(json['subcategory_id'] ?? json['subcategoryId']),
      location: (json['location'] ?? '').toString().trim(),
      starRating: stars,
      roomType: (json['room_type'] ?? json['roomType'] ?? 'Standard Room')
          .toString()
          .trim(),
      extraPrice: _parseInt(
        json['extra_price'] ?? json['extraPrice'] ?? json['price_per_person'],
      ).clamp(0, 100000000),
      amenities: _parseStringList(json['amenities']),
      picture1: _parseNullableString(json['picture1']),
      picture2: _parseNullableString(json['picture2']),
      description: (json['description'] ?? '').toString().trim(),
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
      'subcategory_id': subcategoryId,
      'location': location,
      'star_rating': starRating,
      'room_type': roomType,
      'extra_price': extraPrice,
      'amenities': amenities,
      'picture1': picture1,
      'picture2': picture2,
      'description': description,
      'is_active': isActive,
    };
  }
}
