import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/file_storage_repository.dart';
import '../../models/uploaded_file.dart';
import '../../state/auth_provider.dart';
import '../../state/photo_upload_provider.dart';
import '../theme/app_colors.dart';
import 'app_button.dart';

/// Створює окремий PhotoUploadProvider для частини екрана, де завантажується фото.
/// Фото зберігаються в папці users/{uid}/{folder}/ хмарного сховища.
class PhotoUploadScope extends StatelessWidget {
  const PhotoUploadScope({super.key, required this.folder, required this.child});

  final String folder;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PhotoUploadProvider>(
      create: (context) => PhotoUploadProvider(
        context.read<FileStorageRepository>(),
        userId: context.read<AuthProvider>().user?.uid ?? 'anonymous',
        folder: folder,
      ),
      child: child,
    );
  }
}

/// Кнопка «Завантажити фото»: вибір файлу та завантаження у хмарне сховище.
/// Показує індикатор під час завантаження і текст помилки.
class PhotoUploadButton extends StatelessWidget {
  const PhotoUploadButton({
    super.key,
    required this.onUploaded,
    this.label = 'Завантажити з комп’ютера',
  });

  final ValueChanged<UploadedFile> onUploaded;
  final String label;

  Future<void> _upload(BuildContext context) async {
    final file = await context.read<PhotoUploadProvider>().pickAndUpload();
    if (file != null) onUploaded(file);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PhotoUploadProvider>(
      builder: (context, upload, _) {
        final label = switch (upload.status) {
          UploadStatus.picking => 'Вибір файлу…',
          UploadStatus.uploading => 'Завантаження…',
          _ => this.label,
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              label: label,
              icon: Icons.upload_outlined,
              variant: AppButtonVariant.secondary,
              isLoading: upload.isBusy,
              onPressed: () => _upload(context),
            ),
            if (upload.errorMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                upload.errorMessage!,
                style: const TextStyle(fontSize: 12, color: AppColors.danger),
              ),
            ],
          ],
        );
      },
    );
  }
}
