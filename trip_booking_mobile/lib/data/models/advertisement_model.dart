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

  String? get pictureUrl {
    if (picture.isEmpty) return null;
    if (picture.startsWith('http://') || picture.startsWith('https://')) return picture;
    return 'https://qzfvfypclmrvojiblusw.supabase.co/storage/v1/object/public/advertisements/$picture';
  }

  factory AdvertisementModel.fromJson(Map<String, dynamic> json) {
    return AdvertisementModel(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      companyName: json['company_name'] as String? ?? '',
      picture: json['picture'] as String? ?? '',
      details: json['details'] as String?,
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
