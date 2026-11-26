import 'package:flutter/foundation.dart';

import '../core/data/mock_data.dart';
import '../data/repositories/profile_repository.dart';
import '../data/services/settings_storage.dart';
import '../models/profile_details.dart';
import '../models/user_profile.dart';

/// Налаштування профілю (телефон і мова інтерфейсу).
/// Основна копія — у Cloud Firestore (users/{uid}), локальна копія —
/// у SharedPreferences, щоб дані показувались одразу, ще до відповіді сервера.
class ProfileSettingsProvider extends ChangeNotifier {
  ProfileSettingsProvider(this._storage, this._repository);

  final SettingsStorage _storage;
  final ProfileRepository _repository;

  UserProfile? _user;
  String _phone = '';
  String _language = MockData.languages.first;
  bool _isSyncing = false;
  bool _isSaving = false;
  String? _errorMessage;

  String get phone => _phone;
  String get language => _language;
  bool get isSyncing => _isSyncing;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  /// Викликається з ChangeNotifierProxyProvider, коли змінюється користувач.
  void bindUser(UserProfile? user) {
    final previous = _user;
    _user = user;
    if (user == null) {
      _phone = '';
      _language = MockData.languages.first;
      return;
    }

    if (previous?.uid != user.uid) {
      // 1) Швидко — з локального кешу.
      _phone = _storage.readPhone(user.uid) ?? '';
      _language = _storage.readLanguage(user.uid) ?? MockData.languages.first;
      // 2) Актуальні дані — з Firestore.
      _syncFromCloud(user);
    } else if (previous?.fullName != user.fullName || previous?.photoUrl != user.photoUrl) {
      // Ім'я чи фото змінилися — оновлюємо документ користувача.
      _repository.syncAccount(user).catchError((Object _) {});
    }
  }

  Future<void> _syncFromCloud(UserProfile user) async {
    _isSyncing = true;
    try {
      await _repository.syncAccount(user);
      final details = await _repository.fetchDetails(user.uid);
      if (details != null && _user?.uid == user.uid) {
        _phone = details.phone;
        _language = details.language;
        await _storage.saveProfile(user.uid, phone: _phone, language: _language);
      }
    } catch (_) {
      // Без інтернету залишаються дані з локального кешу.
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Зберігає телефон і мову у Firestore та в локальний кеш.
  Future<bool> save({required String phone, required String language}) async {
    final user = _user;
    if (user == null || _isSaving) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final details = ProfileDetails(phone: phone.trim(), language: language);
      await _repository.saveDetails(user.uid, details);
      await _storage.saveProfile(user.uid, phone: details.phone, language: details.language);
      _phone = details.phone;
      _language = details.language;
      return true;
    } catch (_) {
      _errorMessage = 'Не вдалося зберегти дані профілю. Перевірте інтернет.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
