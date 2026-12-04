import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/config/supabase_config.dart';
import 'data/services/crash_reporting_service.dart';
import 'data/services/settings_storage.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Потрібно перед викликом нативного коду (Firebase, SharedPreferences) до runApp().
  WidgetsFlutterBinding.ensureInitialized();

  AppConfig.log('Запуск застосунку «${AppConfig.appName}»');

  // Підключення до проєкту Firebase (налаштування згенеровано flutterfire configure).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Надсилання необроблених помилок у Firebase Crashlytics.
  CrashReportingService.instance.setupErrorHandlers();

  // Підключення до Supabase (хмарне сховище файлів — Supabase Storage).
  await Supabase.initialize(url: SupabaseConfig.url, publishableKey: SupabaseConfig.anonKey);

  // Локальне сховище налаштувань (SharedPreferences).
  final storage = await SettingsStorage.create();

  AppConfig.log('Ініціалізацію завершено');
  runApp(PostalTrackerApp(storage: storage));
}
