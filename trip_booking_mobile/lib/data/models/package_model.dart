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
  });

  bool get isFamilyTour =>
      categoryName?.toLowerCase().contains('family') ?? (categoryId == 1);

  String? get pictureUrl => _resolveUrl(picture1);
  String? get picture2Url => _resolveUrl(picture2);
  String? get picture3Url => _resolveUrl(picture3);

  static String? _resolveUrl(String? pic) {
    if (pic == null || pic.trim().isEmpty) return null;
    if (pic.startsWith('http://') || pic.startsWith('https://')) return pic;
    return 'https://qzfvfypclmrvojiblusw.supabase.co/storage/v1/object/public/packages/$pic';
  }

  factory PackageModel.fromJson(Map<String, dynamic> json) {
    return PackageModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      categoryId: json['category_id'] as int? ?? 0,
      subcategoryId: json['subcategory_id'] as int? ?? 0,
      price: (json['price'] as num?)?.toInt() ?? 0,
      picture1: json['picture1'] as String?,
      picture2: json['picture2'] as String?,
      picture3: json['picture3'] as String?,
      detail: json['detail'] as String? ?? '',
      noOfDays: (json['no_of_days'] as num?)?.toInt() ?? 1,
      categoryName: json['category_name'] as String?,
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
    };
  }

  List<String> get allPictures {
    final list = <String>[];
    if (pictureUrl != null) list.add(pictureUrl!);
    if (picture2Url != null) list.add(picture2Url!);
    if (picture3Url != null) list.add(picture3Url!);
    return list;
  }
}
