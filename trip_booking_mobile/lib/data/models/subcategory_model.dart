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

  String? get pictureUrl {
    if (picture == null || picture!.trim().isEmpty) return null;
    if (picture!.startsWith('http://') || picture!.startsWith('https://')) return picture;
    return 'https://qzfvfypclmrvojiblusw.supabase.co/storage/v1/object/public/packages/$picture';
  }

  factory SubcategoryModel.fromJson(Map<String, dynamic> json) {
    return SubcategoryModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      categoryId: json['category_id'] as int? ?? 0,
      picture: json['picture'] as String?,
      detail: json['detail'] as String?,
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
