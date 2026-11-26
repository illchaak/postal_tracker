import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/services/crash_reporting_service.dart';
import '../features/auth/login_screen.dart';
import '../features/home/home_shell.dart';
import '../state/auth_provider.dart';

/// Вибирає перший екран залежно від стану входу (AuthProvider):
/// є користувач — головний екран, немає — екран входу.
/// Під час запуску Firebase відновлює попередній сеанс автоматично.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        switch (auth.status) {
          case AuthStatus.unknown:
            // Поки Firebase перевіряє збережений сеанс — індикатор завантаження.
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          case AuthStatus.unauthenticated:
            CrashReportingService.instance.setUserId(null);
            return const LoginScreen();
          case AuthStatus.authenticated:
            final uid = auth.user!.uid;
            CrashReportingService.instance.setUserId(uid);
            return HomeShell(key: ValueKey(uid));
        }
      },
    );
  }
}
