import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';
import '../core/config/supabase_config.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/file_storage_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/shipment_repository.dart';
import '../data/services/analytics_service.dart';
import '../data/services/settings_storage.dart';
import '../state/auth_provider.dart';
import '../state/profile_settings_provider.dart';
import '../state/shipments_provider.dart';
import 'app_routes.dart';

/// Кореневий віджет застосунку «Поштовий трекер».
/// MultiProvider розміщено над MaterialApp, тож стан доступний на всіх
/// екранах і в діалогах.
class PostalTrackerApp extends StatelessWidget {
  const PostalTrackerApp({super.key, required this.storage});

  final SettingsStorage storage;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Залежності (Dependency Injection): локальне сховище та репозиторії.
        Provider<SettingsStorage>.value(value: storage),
        Provider<ShipmentRepository>(
          create: (_) => FirestoreShipmentRepository(FirebaseFirestore.instance),
        ),
        Provider<ProfileRepository>(
          create: (_) => FirestoreProfileRepository(FirebaseFirestore.instance),
        ),
        Provider<FileStorageRepository>(
          create: (_) => SupabaseStorageRepository(Supabase.instance.client, bucket: SupabaseConfig.bucket),
        ),

        // Стан автентифікації та профілю (Firebase Auth).
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(AuthRepository.instance),
        ),

        // Налаштування профілю залежать від того, хто увійшов.
        ChangeNotifierProxyProvider<AuthProvider, ProfileSettingsProvider>(
          create: (context) => ProfileSettingsProvider(
            context.read<SettingsStorage>(),
            context.read<ProfileRepository>(),
          ),
          update: (_, auth, settings) => settings!..bindUser(auth.user),
        ),

        // Посилки поточного користувача з Cloud Firestore.
        ChangeNotifierProxyProvider<AuthProvider, ShipmentsProvider>(
          create: (context) => ShipmentsProvider(
            context.read<ShipmentRepository>(),
            context.read<SettingsStorage>(),
            files: context.read<FileStorageRepository>(),
          ),
          update: (_, auth, shipments) => shipments!..bindUser(auth.user?.uid),
        ),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        // Українська мова для системних елементів (календар, підказки).
        locale: const Locale('uk'),
        supportedLocales: const [Locale('uk'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // Firebase Analytics: автоматичне відстеження переходів між екранами.
        navigatorObservers: [AnalyticsService.instance.observer],
        initialRoute: AppRoutes.root,
        routes: AppRoutes.routes,
        // У dev-збірці у кутку показується позначка DEV.
        builder: (context, child) => AppConfig.isDev
            ? Banner(
                message: 'DEV',
                location: BannerLocation.topEnd,
                color: Colors.orange,
                child: child,
              )
            : child!,
      ),
    );
  }
}
