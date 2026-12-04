import 'package:flutter_test/flutter_test.dart';
import 'package:postal_tracker/core/config/app_config.dart';

/// Без --dart-define застосунок працює з production-значеннями за замовчуванням.
void main() {
  test('значення конфігурації за замовчуванням — production', () {
    expect(AppConfig.env, 'production');
    expect(AppConfig.isDev, isFalse);
    expect(AppConfig.enableLogging, isFalse);
    expect(AppConfig.appName, isNotEmpty);
  });
}
