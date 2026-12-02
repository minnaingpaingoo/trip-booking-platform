import '../services/cloudinary_storage_service.dart';

class AdvertisementModel {
  final int id;
  final String title;
  final String companyName;
  final String picture;
  final String? details;
  final String? linkUrl;

  AdvertisementModel({
    required this.id,
    required this.title,
    required this.companyName,
    required this.picture,
    this.details,
    this.linkUrl,
  });

  String? get pictureUrl => CloudinaryStorageService.resolveImageUrl(
        picture,
        folder: CloudinaryStorageService.advertisementsFolder,
      );

  /// Normalizes and validates an optional vendor URL (`http` or `https`).
  /// Automatically prepends `https://` if a user enters a bare domain such as
  /// `www.example.com` or `facebook.com/vendor`.
  static Uri? normalizeLinkUri(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final withScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(trimmed)
        ? trimmed
        : 'https://$trimmed';

    final uri = Uri.tryParse(withScheme);
    if (uri == null) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.host.isEmpty || !uri.host.contains('.')) return null;
    return uri;
  }

  Uri? get resolvedLinkUri => normalizeLinkUri(linkUrl);

  bool get hasLink => resolvedLinkUri != null;

  AdvertisementModel copyWith({
    int? id,
    String? title,
    String? companyName,
    String? picture,
    String? details,
    String? linkUrl,
    bool clearLinkUrl = false,
  }) {
    return AdvertisementModel(
      id: id ?? this.id,
      title: title ?? this.title,
      companyName: companyName ?? this.companyName,
      picture: picture ?? this.picture,
      details: details ?? this.details,
      linkUrl: clearLinkUrl ? null : (linkUrl ?? this.linkUrl),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static String? _parseNullableString(dynamic value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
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
      details: _parseNullableString(json['details']),
      linkUrl: _parseNullableString(
        json['link_url'] ?? json['linkUrl'] ?? json['url'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'company_name': companyName,
      'picture': picture,
      'details': details,
      'link_url': linkUrl,
    };
  }
}
