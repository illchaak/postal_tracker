import 'package:flutter/foundation.dart';

import '../core/data/mock_data.dart';
import '../data/services/settings_storage.dart';

/// Налаштування профілю, які зберігаються локально на пристрої
/// (телефон і мова інтерфейсу) через SettingsStorage / SharedPreferences.
class ProfileSettingsProvider extends ChangeNotifier {
  ProfileSettingsProvider(this._storage);

  final SettingsStorage _storage;

  String? _uid;
  String _phone = '';
  String _language = MockData.languages.first;
  bool _isSaving = false;

  String get phone => _phone;
  String get language => _language;
  bool get isSaving => _isSaving;

  /// Завантажує налаштування користувача [uid] зі сховища.
  /// Викликається з ChangeNotifierProxyProvider, коли змінюється користувач.
  void loadFor(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    if (uid == null) {
      _phone = '';
      _language = MockData.languages.first;
      return;
    }
    _phone = _storage.readPhone(uid) ?? '';
    _language = _storage.readLanguage(uid) ?? MockData.languages.first;
  }

  Future<void> save({required String phone, required String language}) async {
    final uid = _uid;
    if (uid == null || _isSaving) return;

    _isSaving = true;
    notifyListeners();
    try {
      await _storage.saveProfile(uid, phone: phone.trim(), language: language);
      _phone = phone.trim();
      _language = language;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
