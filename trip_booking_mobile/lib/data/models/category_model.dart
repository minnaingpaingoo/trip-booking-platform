class CategoryModel {
  final int id;
  final String name;

  CategoryModel({
    required this.id,
    required this.name,
  });

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json, {String? docId}) {
    final parsedId = _parseInt(json['id']);
    return CategoryModel(
      id: parsedId != 0 ? parsedId : _parseInt(docId),
      name: json['name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }
}
