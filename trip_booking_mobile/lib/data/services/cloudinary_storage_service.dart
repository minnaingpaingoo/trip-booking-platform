import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Centralized Cloudinary Media Storage service for packages, destinations,
/// advertisements, and customer booking payment slips.
class CloudinaryStorageService {
  static const String cloudName = 'dq4rwikpu';
  static const String assetFolder = 'trip-booking-platform';

  static const String packagesPreset = 'packages';
  static const String advertisementsPreset = 'advertisements';
  static const String paymentReceiptsPreset = 'payment-receipts';
  static const String hotelsPreset = 'hotels';
  static const String vehiclesPreset = 'vehicles';

  static const String packagesFolder = 'packages';
  static const String advertisementsFolder = 'advertisements';
  static const String paymentSlipsFolder = 'payment_slips';
  static const String hotelsFolder = 'hotels';
  static const String vehiclesFolder = 'vehicles';

  static Uri get uploadEndpoint =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

  static bool get isAvailable => cloudName.isNotEmpty;

  /// Returns the dedicated Cloudinary unsigned upload preset for [folder].
  static String presetForFolder(String folder) {
    final normalized = folder.trim().toLowerCase().replaceAll(RegExp(r'^/+|/+$'), '');
    if (normalized == advertisementsFolder || normalized == 'ads') {
      return advertisementsPreset;
    }
    if (normalized == paymentSlipsFolder ||
        normalized == 'payment-receipts' ||
        normalized == 'receipts') {
      return paymentReceiptsPreset;
    }
    if (normalized == hotelsFolder || normalized == 'hotel') {
      return hotelsPreset;
    }
    if (normalized == vehiclesFolder || normalized == 'vehicle') {
      return vehiclesPreset;
    }
    return packagesPreset;
  }

  /// Resolve a stored filename or URL to an HTTP(S) image URL.
  ///
  /// - Full `http(s)://` URLs (Cloudinary `secure_url` or external URLs) are
  ///   returned as-is.
  /// - Relative filenames (e.g. `popa.jpg`) are resolved to Cloudinary delivery
  ///   URLs inside `trip-booking-platform/<folder>/`.
  static String? resolveImageUrl(
    String? pathOrUrl, {
    String folder = packagesFolder,
  }) {
    if (pathOrUrl == null || pathOrUrl.trim().isEmpty) return null;
    final trimmed = pathOrUrl.trim();

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    final normalizedAssetFolder =
        assetFolder.replaceAll(RegExp(r'^/+|/+$'), '');
    final normalizedFolder = folder.replaceAll(RegExp(r'^/+|/+$'), '');
    final normalizedPath = trimmed.replaceFirst(RegExp(r'^/+'), '');

    String relativePath;
    if (normalizedPath.startsWith('$normalizedAssetFolder/')) {
      relativePath = normalizedPath;
    } else if (normalizedFolder.isNotEmpty &&
        normalizedPath.startsWith('$normalizedFolder/')) {
      relativePath = '$normalizedAssetFolder/$normalizedPath';
    } else if (normalizedFolder.isNotEmpty) {
      relativePath = '$normalizedAssetFolder/$normalizedFolder/$normalizedPath';
    } else {
      relativePath = '$normalizedAssetFolder/$normalizedPath';
    }

    final encodedSegments =
        relativePath.split('/').map(Uri.encodeComponent).join('/');
    return 'https://res.cloudinary.com/$cloudName/image/upload/$encodedSegments';
  }

  /// Upload image bytes to Cloudinary using the unsigned upload preset for
  /// [folder] and return the public HTTPS `secure_url`.
  Future<String> uploadImage({
    required Uint8List bytes,
    required String originalName,
    String folder = packagesFolder,
    String prefix = 'dest',
    String? uploadPreset,
  }) async {
    if (!isAvailable) {
      throw StateError('Cloudinary configuration is missing.');
    }

    final extension = originalName.contains('.')
        ? originalName.split('.').last.toLowerCase()
        : 'jpg';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final micro = DateTime.now().microsecond;
    final publicId = '${prefix}_${timestamp}_$micro';
    final fileName = '$publicId.$extension';

    final normalizedAssetFolder =
        assetFolder.replaceAll(RegExp(r'^/+|/+$'), '');
    final normalizedFolder = folder.replaceAll(RegExp(r'^/+|/+$'), '');
    final targetFolder = normalizedFolder.isEmpty
        ? normalizedAssetFolder
        : '$normalizedAssetFolder/$normalizedFolder';
    final resolvedPreset = uploadPreset ?? presetForFolder(normalizedFolder);

    final request = http.MultipartRequest('POST', uploadEndpoint)
      ..fields['upload_preset'] = resolvedPreset
      ..fields['folder'] = targetFolder
      ..fields['public_id'] = publicId
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: fileName,
        ),
      );

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();

    if (streamedResponse.statusCode < 200 ||
        streamedResponse.statusCode >= 300) {
      String message = responseBody;
      try {
        final decoded = jsonDecode(responseBody);
        if (decoded is Map && decoded['error'] is Map) {
          message = decoded['error']['message']?.toString() ?? responseBody;
        }
      } catch (_) {}
      throw Exception(
        'Cloudinary upload failed (${streamedResponse.statusCode}): $message',
      );
    }

    final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
    final secureUrl =
        decoded['secure_url']?.toString() ?? decoded['url']?.toString();
    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Cloudinary upload succeeded without returning a URL.');
    }

    debugPrint(
      '[CloudinaryStorageService] Uploaded image (preset=$resolvedPreset, $targetFolder/$publicId): $secureUrl',
    );
    return secureUrl;
  }

  /// Upload a customer payment receipt / transfer slip using the
  /// `payment-receipts` unsigned preset.
  Future<String> uploadPaymentSlip({
    required Uint8List bytes,
    required String originalName,
    String prefix = 'slip',
  }) {
    return uploadImage(
      bytes: bytes,
      originalName: originalName,
      folder: paymentSlipsFolder,
      prefix: prefix,
      uploadPreset: paymentReceiptsPreset,
    );
  }

  /// Client apps use unsigned presets without embedding Cloudinary API secrets,
  /// so remote asset deletion is safely skipped on the client.
  Future<bool> deleteFile({
    required String? imageUrlOrPath,
    String folder = packagesFolder,
  }) async {
    if (imageUrlOrPath == null || imageUrlOrPath.trim().isEmpty) return false;
    debugPrint(
      '[CloudinaryStorageService] Client-side delete skipped for unsigned preset: $imageUrlOrPath',
    );
    return false;
  }
}
