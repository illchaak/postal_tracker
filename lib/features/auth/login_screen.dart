import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_layout.dart';
import '../../core/widgets/message_banner.dart';
import '../../state/auth_provider.dart';

/// Екран входу за email і паролем (FR2).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  /// Повідомлення після виходу з акаунта («Ви вийшли з акаунта»).
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _infoMessage = auth.takePendingMessage();
    auth.clearError();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy) return; // блокування повторного надсилання
    if (!_formKey.currentState!.validate()) return; // локальна валідація

    setState(() => _infoMessage = null);
    // Стан завантаження і помилка зберігаються в AuthProvider.
    // Після успішного входу AuthGate сам відкриє головний екран.
    await auth.signIn(email: _emailController.text, password: _passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // context.watch — екран перебудовується, коли змінюється AuthProvider.
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.isBusyWith(AuthAction.signIn);
    final errorMessage = auth.errorFor(AuthAction.signIn);

    return AuthLayout(
      children: [
        const Center(child: AppLogo()),
        const SizedBox(height: 20),
        Text('Трекер поштових відправлень', textAlign: TextAlign.center, style: textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          'Увійдіть, щоб переглянути свої посилки',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        if (_infoMessage != null) ...[
          MessageBanner(message: _infoMessage!, type: MessageType.info),
          const SizedBox(height: 16),
        ],
        if (errorMessage != null) ...[
          MessageBanner(message: errorMessage),
          const SizedBox(height: 16),
        ],
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Електронна пошта',
                hint: 'name@example.com',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: !isLoading,
                validator: Validators.email,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Пароль',
                hint: 'Введіть пароль',
                controller: _passwordController,
                isPassword: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !isLoading,
                validator: Validators.loginPassword,
                onFieldSubmitted: (_) => _signIn(),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: isLoading ? null : () => Navigator.pushNamed(context, AppRoutes.resetPassword),
            child: const Text('Забули пароль?'),
          ),
        ),
        const SizedBox(height: 4),
        AppButton(
          label: isLoading ? 'Вхід…' : 'Увійти',
          expanded: true,
          height: 40,
          isLoading: isLoading,
          onPressed: _signIn,
        ),
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Немає акаунта?', style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pushNamed(context, AppRoutes.register),
              child: const Text('Зареєструватися', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }
}
