import '../services/cloudinary_storage_service.dart';

class SubcategoryModel {
  final int id;
  final String name;
  final int categoryId;
  final String? picture;
  final String? detail;

  SubcategoryModel({
    required this.id,
    required this.name,
    required this.categoryId,
    this.picture,
    this.detail,
  });

  String? get pictureUrl => CloudinaryStorageService.resolveImageUrl(
        picture,
        folder: CloudinaryStorageService.packagesFolder,
      );

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  factory SubcategoryModel.fromJson(
    Map<String, dynamic> json, {
    String? docId,
  }) {
    final parsedId = _parseInt(json['id']);
    return SubcategoryModel(
      id: parsedId != 0 ? parsedId : _parseInt(docId),
      name: json['name']?.toString() ?? '',
      categoryId: _parseInt(json['category_id'] ?? json['categoryId']),
      picture: json['picture']?.toString(),
      detail: json['detail']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category_id': categoryId,
      'picture': picture,
      'detail': detail,
    };
  }
}
