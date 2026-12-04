/// Конфігурація середовища виконання (dev / prod).
///
/// Значення передаються під час запуску чи збирання через
/// `--dart-define-from-file=config/dev.json` (або `config/prod.json`),
/// тому перемикання середовища не потребує редагування коду.
/// Без параметрів застосунок працює в production-режимі.
class AppConfig {
  AppConfig._();

  /// Назва середовища: development або production.
  static const String env = String.fromEnvironment('APP_ENV', defaultValue: 'production');

  /// Назва застосунку (заголовок вікна).
  static const String appName = String.fromEnvironment('APP_NAME', defaultValue: 'Поштовий трекер');

  /// Чи виводити докладні службові повідомлення в консоль.
  static const bool enableLogging = bool.fromEnvironment('ENABLE_LOGGING', defaultValue: false);

  static bool get isDev => env == 'development';

  /// Службове повідомлення в консоль (лише коли логування ввімкнено).
  static void log(String message) {
    if (enableLogging) {
      // ignore: avoid_print
      print('[$env] $message');
    }
  }
}
