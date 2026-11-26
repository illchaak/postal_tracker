import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Вибране користувачем зображення.
class PickedImage {
  const PickedImage({required this.name, required this.bytes, required this.contentType});

  final String name;
  final Uint8List bytes;
  final String contentType;
}

/// Вибір зображення з диска через системне вікно macOS (пакет file_picker).
class ImageFilePicker {
  const ImageFilePicker();

  static const _contentTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'heic': 'image/heic',
  };

  /// Повертає null, якщо користувач закрив вікно без вибору.
  Future<PickedImage?> pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _contentTypes.keys.toList(),
      withData: true, // одразу прочитати файл у пам'ять (bytes)
    );
    final file = result?.files.singleOrNull;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return null;

    final extension = (file.extension ?? 'jpg').toLowerCase();
    return PickedImage(
      name: file.name,
      bytes: bytes,
      contentType: _contentTypes[extension] ?? 'image/jpeg',
    );
  }
}
