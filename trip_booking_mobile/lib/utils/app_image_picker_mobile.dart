import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class PickedImageData {
  final Uint8List bytes;
  final String name;

  PickedImageData({required this.bytes, required this.name});
}

/// Mobile/Desktop image picker using ImagePicker
Future<PickedImageData?> pickImageFromDevice() async {
  try {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      return PickedImageData(bytes: bytes, name: picked.name);
    }
    return null;
  } catch (e) {
    debugPrint('[AppImagePickerMobile] Error picking image: $e');
    rethrow;
  }
}
