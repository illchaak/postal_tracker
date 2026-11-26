import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/uploaded_file.dart';

/// Інтерфейс хмарного файлового сховища.
abstract class FileStorageRepository {
  /// Завантажує зображення у папку users/{userId}/{folder}/ і повертає посилання.
  Future<UploadedFile> uploadImage({
    required String userId,
    required String folder,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> delete(String path);
}

/// Реалізація через Supabase Storage (публічний бакет postal-tracker).
/// Автентифікація користувачів — через Firebase, тому файли кожного
/// користувача зберігаються в окремій папці з його Firebase uid.
class SupabaseStorageRepository implements FileStorageRepository {
  SupabaseStorageRepository(this._client, {this.bucket = 'postal-tracker'});

  final SupabaseClient _client;
  final String bucket;

  @override
  Future<UploadedFile> uploadImage({
    required String userId,
    required String folder,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    // Унікальне ім'я: час + розширення оригінального файлу.
    final extension = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
    final path = 'users/$userId/$folder/${DateTime.now().millisecondsSinceEpoch}.$extension';

    final storage = _client.storage.from(bucket);
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: false),
    );
    return UploadedFile(path: path, url: storage.getPublicUrl(path));
  }

  @override
  Future<void> delete(String path) async {
    await _client.storage.from(bucket).remove([path]);
  }
}
