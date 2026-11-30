class TripDateModel {
  final int id;
  final int? subcategoryId;
  final int packageId;
  final String departureDate; // YYYY-MM-DD

  TripDateModel({
    required this.id,
    this.subcategoryId,
    required this.packageId,
    required this.departureDate,
  });

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    final parsed = _parseInt(value);
    return parsed == 0 && value != 0 && value != '0' ? null : parsed;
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subcategory_id': subcategoryId,
      'package_id': packageId,
      'departure_date': departureDate,
    };
  }
}
