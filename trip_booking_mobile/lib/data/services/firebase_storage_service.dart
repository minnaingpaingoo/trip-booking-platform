import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// Centralized Firebase Cloud Storage service for packages, destinations,
/// advertisements, and customer booking signatures.
class FirebaseStorageService {
  static const String storageBucket =
      'trip-booking-platform-ddb2b.firebasestorage.app';

  static const String packagesFolder = 'packages';
  static const String advertisementsFolder = 'advertisements';
  static const String signaturesFolder = 'signatures';

  static bool get isAvailable => Firebase.apps.isNotEmpty;

  FirebaseStorage get _storage => FirebaseStorage.instance;

  /// Resolve a stored filename or URL to an HTTP(S) image URL.
  ///
  /// - Full `http(s)://` URLs are returned as-is.
  /// - Relative filenames (e.g. `popa.jpg`) are resolved to Firebase Storage
  ///   public media URLs inside [folder].
  static String? resolveImageUrl(
    String? pathOrUrl, {
    String folder = packagesFolder,
  }) {
    if (pathOrUrl == null || pathOrUrl.trim().isEmpty) return null;
    final trimmed = pathOrUrl.trim();

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    final normalizedFolder = folder.replaceAll(RegExp(r'^/+|/+$'), '');
    final normalizedPath = trimmed.replaceFirst(RegExp(r'^/+'), '');
    final objectPath = (normalizedFolder.isEmpty ||
            normalizedPath.startsWith('$normalizedFolder/'))
        ? normalizedPath
        : '$normalizedFolder/$normalizedPath';

    final encodedPath = Uri.encodeComponent(objectPath);
    return 'https://firebasestorage.googleapis.com/v0/b/$storageBucket/o/$encodedPath?alt=media';
  }

  /// Upload image bytes into [folder] and return its Firebase download URL.
  Future<String> uploadImage({
    required Uint8List bytes,
    required String originalName,
    String folder = packagesFolder,
    String prefix = 'dest',
  }) async {
    if (!isAvailable) {
      throw StateError(
        'Firebase Storage is not initialized on this platform.',
      );
    }

    final extension = originalName.contains('.')
        ? originalName.split('.').last.toLowerCase()
        : 'jpg';
    final fileName =
        '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}.$extension';

    final normalizedFolder = folder.replaceAll(RegExp(r'^/+|/+$'), '');
    final objectPath =
        normalizedFolder.isEmpty ? fileName : '$normalizedFolder/$fileName';

    final ref = _storage.ref().child(objectPath);
    await ref.putData(
      bytes,
      SettableMetadata(contentType: _mimeTypeForExtension(extension)),
    );

    final downloadUrl = await ref.getDownloadURL();
    debugPrint(
      '[FirebaseStorageService] Uploaded image ($objectPath): $downloadUrl',
    );
    return downloadUrl;
  }

  /// Upload a customer digital signature PNG into the `signatures/` folder.
  Future<String> uploadSignature({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (!isAvailable) {
      throw StateError(
        'Firebase Storage is not initialized on this platform.',
      );
    }

    final normalizedName = fileName.replaceFirst(RegExp(r'^/+'), '');
    final objectPath = normalizedName.startsWith('$signaturesFolder/')
        ? normalizedName
        : '$signaturesFolder/$normalizedName';

    final ref = _storage.ref().child(objectPath);
    await ref.putData(
      bytes,
      SettableMetadata(contentType: 'image/png'),
    );

    final downloadUrl = await ref.getDownloadURL();
    debugPrint(
      '[FirebaseStorageService] Uploaded signature ($objectPath): $downloadUrl',
    );
    return downloadUrl;
  }

  /// Delete a file from Firebase Storage using either a full Firebase Storage
  /// URL (`https://firebasestorage.googleapis.com/...` or `gs://...`) or a
  /// relative filename/path inside [folder].
  Future<bool> deleteFile({
    required String? imageUrlOrPath,
    String folder = packagesFolder,
  }) async {
    if (imageUrlOrPath == null || imageUrlOrPath.trim().isEmpty) return false;
    if (!isAvailable) return false;

    try {
      final cleanPath = imageUrlOrPath.trim();

      if (cleanPath.startsWith('gs://') ||
          ((cleanPath.startsWith('http://') ||
                  cleanPath.startsWith('https://')) &&
              (cleanPath.contains('firebasestorage.googleapis.com') ||
                  cleanPath.contains(storageBucket)))) {
        debugPrint(
          '[FirebaseStorageService] Deleting file by URL: $cleanPath',
        );
        await _storage.refFromURL(cleanPath).delete();
        return true;
      }

      if (cleanPath.startsWith('http://') || cleanPath.startsWith('https://')) {
        debugPrint(
          '[FirebaseStorageService] deleteFile skipped (not a Firebase Storage URL): $cleanPath',
        );
        return false;
      }

      var relativePath = cleanPath;
      if (relativePath.contains('?')) {
        relativePath = relativePath.split('?').first;
      }
      relativePath = Uri.decodeComponent(relativePath).replaceFirst(
        RegExp(r'^/+'),
        '',
      );
      if (relativePath.isEmpty) return false;

      final normalizedFolder = folder.replaceAll(RegExp(r'^/+|/+$'), '');
      final objectPath = (normalizedFolder.isEmpty ||
              relativePath.startsWith('$normalizedFolder/'))
          ? relativePath
          : '$normalizedFolder/$relativePath';

      debugPrint(
        '[FirebaseStorageService] Deleting file by path: $objectPath',
      );
      await _storage.ref().child(objectPath).delete();
      return true;
    } catch (e) {
      debugPrint('[FirebaseStorageService] deleteFile warning (ignored): $e');
      return false;
    }
  }

  static String _mimeTypeForExtension(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }
}
