import '../services/firebase_storage_service.dart';

class AdvertisementModel {
  final int id;
  final String title;
  final String companyName;
  final String picture;
  final String? details;

  AdvertisementModel({
    required this.id,
    required this.title,
    required this.companyName,
    required this.picture,
    this.details,
  });

  String? get pictureUrl => FirebaseStorageService.resolveImageUrl(
        picture,
        folder: FirebaseStorageService.advertisementsFolder,
      );

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  factory AdvertisementModel.fromJson(
    Map<String, dynamic> json, {
    String? docId,
  }) {
    final parsedId = _parseInt(json['id']);
    return AdvertisementModel(
      id: parsedId != 0 ? parsedId : _parseInt(docId),
      title: json['title']?.toString() ?? '',
      companyName:
          (json['company_name'] ?? json['companyName'])?.toString() ?? '',
      picture: json['picture']?.toString() ?? '',
      details: json['details']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'company_name': companyName,
      'picture': picture,
      'details': details,
    };
  }
}
