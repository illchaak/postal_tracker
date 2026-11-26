import 'package:shared_preferences/shared_preferences.dart';

/// Локальне сховище налаштувань на пристрої (SharedPreferences, key–value).
/// Зберігає вигляд і сортування списку посилок, а також локальну копію (кеш)
/// телефону та мови профілю — основна копія профілю з ЛР6 у Cloud Firestore.
/// Налаштування профілю зберігаються окремо для кожного користувача (за uid).
class SettingsStorage {
  SettingsStorage(this._prefs);

  final SharedPreferences _prefs;

  /// Створює сховище (SharedPreferences відкривається асинхронно).
  static Future<SettingsStorage> create() async {
    return SettingsStorage(await SharedPreferences.getInstance());
  }

  static const _phoneKey = 'phone';
  static const _languageKey = 'language';
  static const _sortKey = 'shipments_sort';
  static const _gridViewKey = 'shipments_grid_view';

  String _userKey(String uid, String key) => 'user_${uid}_$key';

  // ---------- Профіль користувача ----------

  String? readPhone(String uid) => _prefs.getString(_userKey(uid, _phoneKey));

  String? readLanguage(String uid) => _prefs.getString(_userKey(uid, _languageKey));

  Future<void> saveProfile(String uid, {required String phone, required String language}) async {
    await _prefs.setString(_userKey(uid, _phoneKey), phone);
    await _prefs.setString(_userKey(uid, _languageKey), language);
  }

  // ---------- Налаштування списку посилок ----------

  String? readSort() => _prefs.getString(_sortKey);

  Future<void> saveSort(String value) => _prefs.setString(_sortKey, value);

  bool readGridView() => _prefs.getBool(_gridViewKey) ?? false;

  Future<void> saveGridView(bool value) => _prefs.setBool(_gridViewKey, value);
}
