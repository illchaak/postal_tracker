import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../state/auth_provider.dart';

/// Перебудовує частину інтерфейсу, коли змінюються дані користувача
/// (наприклад, після зміни імені чи фото профілю).
/// Consumer розміщено якомога глибше, щоб перебудовувалась лише ця частина.
class UserBuilder extends StatelessWidget {
  const UserBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, UserProfile user) builder;

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = auth.user;
        if (user == null) return const SizedBox.shrink();
        return builder(context, user);
      },
    );
  }
}
