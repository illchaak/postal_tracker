/// Файл, завантажений у хмарне сховище.
class UploadedFile {
  const UploadedFile({required this.path, required this.url});

  /// Шлях усередині бакета, наприклад `users/{uid}/shipments/123.jpg`.
  final String path;

  /// Публічне посилання на файл.
  final String url;
}
