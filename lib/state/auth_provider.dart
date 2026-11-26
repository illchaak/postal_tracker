import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repositories/auth_exception.dart';
import '../data/repositories/auth_repository.dart';
import '../data/services/analytics_service.dart';
import '../models/user_profile.dart';

/// Стан перевірки сеансу під час запуску.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Операції, для яких окремо показується завантаження та помилка.
enum AuthAction { signIn, signUp, resetPassword, signOut, updateName, updatePhoto, changePassword }

/// Модель стану автентифікації та профілю користувача (Provider + ChangeNotifier).
/// Зберігає поточного користувача, операцію, що виконується, і текст помилки.
/// Після кожної зміни викликає notifyListeners(), і віджети, підписані через
/// Consumer / context.watch, перебудовуються автоматично.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    // userChanges(): вхід, вихід, а також зміна імені чи фото профілю.
    _subscription = _repository.profileChanges().listen(_onUserChanged);
  }

  final AuthRepository _repository;
  late final StreamSubscription<UserProfile?> _subscription;

  AuthStatus _status = AuthStatus.unknown;
  UserProfile? _user;
  AuthAction? _busyAction;
  AuthAction? _failedAction;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserProfile? get user => _user;

  /// Чи виконується зараз будь-яка операція.
  bool get isBusy => _busyAction != null;

  /// Чи виконується саме ця операція (для індикатора на потрібній кнопці).
  bool isBusyWith(AuthAction action) => _busyAction == action;

  /// Помилка останньої невдалої операції [action] або null.
  String? errorFor(AuthAction action) => _failedAction == action ? _errorMessage : null;

  /// Прибирає стару помилку (без перебудови — викликається при відкритті екрана).
  void clearError() {
    _failedAction = null;
    _errorMessage = null;
  }

  void _onUserChanged(UserProfile? user) {
    _user = user;
    _status = user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    AnalyticsService.instance.setUserId(user?.uid);
    notifyListeners();
  }

  // ---------- Реєстрація та вхід ----------

  Future<bool> signIn({required String email, required String password}) async {
    final ok = await _perform(AuthAction.signIn, () => _repository.signIn(email: email, password: password));
    if (ok) AnalyticsService.instance.logLogin();
    return ok;
  }

  Future<bool> signUp({required String name, required String email, required String password}) async {
    final ok = await _perform(
      AuthAction.signUp,
      () => _repository.signUp(name: name, email: email, password: password),
    );
    if (ok) AnalyticsService.instance.logSignUp();
    return ok;
  }

  Future<bool> sendPasswordReset(String email) {
    return _perform(AuthAction.resetPassword, () => _repository.sendPasswordResetEmail(email: email));
  }

  Future<bool> signOut() => _perform(AuthAction.signOut, _repository.signOut);

  /// Повідомлення для показу після входу, реєстрації чи виходу.
  String? takePendingMessage() => _repository.takePendingMessage();

  // ---------- Профіль ----------

  Future<bool> updateName(String name) {
    return _perform(AuthAction.updateName, () => _repository.updateDisplayName(name));
  }

  Future<bool> updatePhoto(String url) async {
    final ok = await _perform(AuthAction.updatePhoto, () => _repository.updatePhotoUrl(url));
    if (ok) AnalyticsService.instance.logProfilePhotoChanged();
    return ok;
  }

  Future<bool> changePassword({required String currentPassword, required String newPassword}) async {
    final ok = await _perform(
      AuthAction.changePassword,
      () => _repository.changePassword(currentPassword: currentPassword, newPassword: newPassword),
    );
    if (ok) AnalyticsService.instance.logPasswordChanged();
    return ok;
  }

  // ---------- Спільна логіка станів ----------

  /// Виконує запит: вмикає завантаження, ловить помилку, вимикає завантаження.
  /// Повертає true, якщо операція успішна.
  Future<bool> _perform(AuthAction action, Future<void> Function() request) async {
    if (_busyAction != null) return false; // блокування повторного надсилання

    _busyAction = action;
    clearError();
    notifyListeners();

    try {
      await request();
      return true;
    } on AuthException catch (e) {
      _failedAction = action;
      _errorMessage = e.message;
      return false;
    } finally {
      _busyAction = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
