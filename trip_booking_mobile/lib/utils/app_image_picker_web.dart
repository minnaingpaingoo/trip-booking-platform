import 'dart:async';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

class PickedImageData {
  final Uint8List bytes;
  final String name;

  PickedImageData({required this.bytes, required this.name});
}

/// Web-native image picker using package:web and FileReader
Future<PickedImageData?> pickImageFromDevice() async {
  try {
    final completer = Completer<PickedImageData?>();
    final input = web.document.createElement('input') as web.HTMLInputElement;
    input.type = 'file';
    input.accept = 'image/*';
    input.style.display = 'none';
    web.document.body?.appendChild(input);

    input.onchange = (web.Event event) {
      final files = input.files;
      if (files != null && files.length > 0) {
        final file = files.item(0)!;
        final reader = web.FileReader();
        reader.onloadend = (web.ProgressEvent e) {
          final result = reader.result;
          if (result != null) {
            final buffer = (result as JSArrayBuffer).toDart;
            final bytes = buffer.asUint8List();
            if (!completer.isCompleted) {
              completer.complete(PickedImageData(bytes: bytes, name: file.name));
            }
          } else {
            if (!completer.isCompleted) {
              completer.complete(null);
            }
          }
          input.remove();
        }.toJS;
        reader.onerror = (web.Event e) {
          if (!completer.isCompleted) {
            completer.complete(null);
          }
          input.remove();
        }.toJS;
        reader.readAsArrayBuffer(file);
      } else {
        if (!completer.isCompleted) {
          completer.complete(null);
        }
        input.remove();
      }
    }.toJS;

    input.oncancel = (web.Event event) {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
      input.remove();
    }.toJS;

    input.click();

    return await completer.future.timeout(
      const Duration(minutes: 5),
      onTimeout: () {
        input.remove();
        return null;
      },
    );
  } catch (e) {
    debugPrint('[AppImagePickerWeb] Error picking image: $e');
    return null;
  }
}
