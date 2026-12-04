import 'package:flutter/foundation.dart';

import '../data/repositories/file_storage_repository.dart';
import '../data/services/image_file_picker.dart';
import '../models/uploaded_file.dart';

/// Стан завантаження фото.
enum UploadStatus { idle, picking, uploading, success, failure }

/// Менеджер стану завантаження фото у хмарне сховище (Provider + ChangeNotifier):
/// вибір файлу → перевірка розміру → завантаження через FileStorageRepository.
/// Створюється окремо для кожного місця, де завантажується фото
/// (форма посилки, екран деталей, вибір фото профілю).
class PhotoUploadProvider extends ChangeNotifier {
  PhotoUploadProvider(
    this._storage, {
    required this.userId,
    required this.folder,
    ImageFilePicker picker = const ImageFilePicker(),
  }) : _picker = picker; // ignore: prefer_initializing_formals

  /// Максимальний розмір файлу — 5 МБ (як у налаштуваннях бакета).
  static const int maxBytes = 5 * 1024 * 1024;

  final FileStorageRepository _storage;
  final ImageFilePicker _picker;
  final String userId;
  final String folder;

  UploadStatus _status = UploadStatus.idle;
  String? _errorMessage;
  UploadedFile? _uploaded;

  UploadStatus get status => _status;
  bool get isBusy => _status == UploadStatus.picking || _status == UploadStatus.uploading;
  String? get errorMessage => _errorMessage;
  UploadedFile? get uploaded => _uploaded;

  /// Повертає завантажений файл або null (скасовано чи помилка).
  Future<UploadedFile?> pickAndUpload() async {
    if (isBusy) return null;
    _setStatus(UploadStatus.picking);

    try {
      final image = await _picker.pickImage();
      if (image == null) {
        _setStatus(UploadStatus.idle); // користувач закрив вікно
        return null;
      }
      if (image.bytes.length > maxBytes) {
        _fail('Файл завеликий. Оберіть зображення до 5 МБ.');
        return null;
      }

      _setStatus(UploadStatus.uploading);
      _uploaded = await _storage.uploadImage(
        userId: userId,
        folder: folder,
        fileName: image.name,
        bytes: image.bytes,
        contentType: image.contentType,
      );
      _setStatus(UploadStatus.success);
      return _uploaded;
    } catch (_) {
      _fail('Не вдалося завантажити фото. Перевірте інтернет і спробуйте ще раз.');
      return null;
    }
  }

  void _setStatus(UploadStatus status) {
    _status = status;
    if (status != UploadStatus.failure) _errorMessage = null;
    notifyListeners();
  }

  void _fail(String message) {
    _errorMessage = message;
    _status = UploadStatus.failure;
    notifyListeners();
  }
}
