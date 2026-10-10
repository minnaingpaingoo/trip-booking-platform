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

  factory TripDateModel.fromJson(Map<String, dynamic> json) {
    return TripDateModel(
      id: json['id'] as int,
      subcategoryId: json['subcategory_id'] as int?,
      packageId: json['package_id'] as int,
      departureDate: json['departure_date'] as String? ?? '',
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
