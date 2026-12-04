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
  /// (file_picker v12+: pickFile() повертає один PlatformFile або null,
  /// а вміст файлу читається методом readAsBytes()).
  Future<PickedImage?> pickImage() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: _contentTypes.keys.toList(),
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    final name = file.name;
    final extension = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
    return PickedImage(
      name: name,
      bytes: bytes,
      contentType: _contentTypes[extension] ?? 'image/jpeg',
    );
  }
}
