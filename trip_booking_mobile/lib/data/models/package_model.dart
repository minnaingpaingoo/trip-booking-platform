import '../services/cloudinary_storage_service.dart';

class PackageModel {
  final int id;
  final String name;
  final int categoryId;
  final int subcategoryId;
  final int price;
  final String? picture1;
  final String? picture2;
  final String? picture3;
  final String detail;
  final int noOfDays;
  final String? categoryName;
  final bool isPopular;

  PackageModel({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.subcategoryId,
    required this.price,
    this.picture1,
    this.picture2,
    this.picture3,
    required this.detail,
    required this.noOfDays,
    this.categoryName,
    this.isPopular = false,
  });

  bool get isFamilyTour =>
      (categoryName ?? resolvedCategoryName)?.toLowerCase().contains('family') ?? (categoryId == 1);

  String? get resolvedCategoryName {
    if (categoryName != null && categoryName!.isNotEmpty) return categoryName;
    switch (categoryId) {
      case 1:
        return 'Family Tours';
      case 2:
        return 'Hiking Tours';
      case 3:
        return 'Beach Relax Tours';
      case 4:
        return 'Special Event Tours';
      case 5:
        return 'Island Tours';
      default:
        return categoryName;
    }
  }

  /// Cover Photo: primary is picture1, falls back to picture2 or picture3
  String? get pictureUrl => _resolveUrl(picture1 ?? picture2 ?? picture3);
  String? get picture2Url => _resolveUrl(picture2);
  String? get picture3Url => _resolveUrl(picture3);

  static String? _resolveUrl(String? pic) {
    return CloudinaryStorageService.resolveImageUrl(
      pic,
      folder: CloudinaryStorageService.packagesFolder,
    );
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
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

  factory PackageModel.fromJson(Map<String, dynamic> json, {String? docId}) {
    final parsedId = _parseInt(json['id']);
    return PackageModel(
      id: parsedId != 0 ? parsedId : _parseInt(docId),
      name: json['name']?.toString() ?? '',
      categoryId: _parseInt(json['category_id'] ?? json['categoryId']),
      subcategoryId: _parseInt(json['subcategory_id'] ?? json['subcategoryId']),
      price: _parseInt(json['price']),
      picture1: json['picture1']?.toString(),
      picture2: json['picture2']?.toString(),
      picture3: json['picture3']?.toString(),
      detail: json['detail']?.toString() ?? '',
      noOfDays: _parseInt(json['no_of_days'] ?? json['noOfDays'], fallback: 1),
      categoryName: (json['category_name'] ?? json['categoryName'])?.toString(),
      isPopular: _parseBool(json['is_popular'] ?? json['isPopular']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'price': price,
      'picture1': picture1,
      'picture2': picture2,
      'picture3': picture3,
      'detail': detail,
      'no_of_days': noOfDays,
      if (categoryName != null && categoryName!.isNotEmpty)
        'category_name': categoryName,
      'is_popular': isPopular,
    };
  }

  PackageModel copyWith({
    int? id,
    String? name,
    int? categoryId,
    int? subcategoryId,
    int? price,
    String? picture1,
    String? picture2,
    String? picture3,
    String? detail,
    int? noOfDays,
    String? categoryName,
    bool? isPopular,
  }) {
    return PackageModel(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      price: price ?? this.price,
      picture1: picture1 ?? this.picture1,
      picture2: picture2 ?? this.picture2,
      picture3: picture3 ?? this.picture3,
      detail: detail ?? this.detail,
      noOfDays: noOfDays ?? this.noOfDays,
      categoryName: categoryName ?? this.categoryName,
      isPopular: isPopular ?? this.isPopular,
    );
  }

  List<String> get allPictures {
    final list = <String>[];
    if (pictureUrl != null) list.add(pictureUrl!);
    if (picture2Url != null) list.add(picture2Url!);
    if (picture3Url != null) list.add(picture3Url!);
    return list;
  }
}

