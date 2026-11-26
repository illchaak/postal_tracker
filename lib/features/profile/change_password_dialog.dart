import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/message_banner.dart';
import '../../state/auth_provider.dart';

/// Модальна панель зміни пароля (FR13).
/// Повертає true, якщо пароль успішно змінено.
class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  /// Локальна помилка (новий пароль збігається з поточним).
  String? _localError;

  @override
  void initState() {
    super.initState();
    context.read<AuthProvider>().clearError();
  }

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy) return;
    if (!_formKey.currentState!.validate()) return;

    if (_currentController.text == _newController.text) {
      setState(() => _localError = 'Новий пароль має відрізнятися від поточного.');
      return;
    }
    setState(() => _localError = null);

    // Помилки (неправильний поточний пароль, requires-recent-login, мережа)
    // зберігаються в AuthProvider і показуються через errorFor().
    final success = await auth.changePassword(
      currentPassword: _currentController.text,
      newPassword: _newController.text,
    );
    if (success && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.isBusyWith(AuthAction.changePassword);
    final errorMessage = _localError ?? auth.errorFor(AuthAction.changePassword);

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Зміна пароля', style: textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'Мінімум 8 символів, літери та цифри',
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                if (errorMessage != null) ...[
                  MessageBanner(message: errorMessage),
                  const SizedBox(height: 14),
                ],
                AppTextField(
                  label: 'Поточний пароль',
                  controller: _currentController,
                  isPassword: true,
                  enabled: !isLoading,
                  validator: Validators.loginPassword,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Новий пароль',
                  controller: _newController,
                  isPassword: true,
                  enabled: !isLoading,
                  validator: Validators.newPassword,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Підтвердження нового пароля',
                  controller: _confirmController,
                  isPassword: true,
                  enabled: !isLoading,
                  validator: Validators.confirmPassword(_newController),
                  onFieldSubmitted: (_) => _changePassword(),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: 'Скасувати',
                      variant: AppButtonVariant.secondary,
                      onPressed: isLoading ? null : () => Navigator.pop(context, false),
                    ),
                    const SizedBox(width: 12),
                    AppButton(
                      label: 'Змінити пароль',
                      isLoading: isLoading,
                      onPressed: _changePassword,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
