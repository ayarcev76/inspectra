import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/user.dart';
import '../../data/repositories/auth_repository.dart';
import '../sync/sync_service.dart';

/// Состояние аутентификации и первичной загрузки данных для UI.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository, {SyncService? syncService})
      : _sync = syncService {
    _repository.onSessionExpired = _onSessionExpired;
  }

  final AuthRepository _repository;
  final SyncService? _sync;

  /// Верхний предел ожидания восстановления сессии — чтобы анимированная
  /// заставка не зависала из-за долгого прозвона сервера в офлайн-режиме.
  static const Duration _restoreTimeout = Duration(seconds: 6);

  User? _user;
  bool _initializing = true;
  bool _busy = false;
  String? _error;

  bool _needsBootstrap = false;
  bool _bootstrapping = false;
  double _bootstrapProgress = 0;
  String? _bootstrapStage;
  String? _bootstrapError;

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get initializing => _initializing;
  bool get busy => _busy;
  String? get error => _error;
  bool get hasBiometricLogin => _repository.hasBiometricLogin;

  /// Нужна ли первичная загрузка данных перед входом в рабочие экраны.
  bool get needsBootstrap => isAuthenticated && _needsBootstrap;
  bool get bootstrapping => _bootstrapping;
  double get bootstrapProgress => _bootstrapProgress;
  String? get bootstrapStage => _bootstrapStage;
  String? get bootstrapError => _bootstrapError;

  /// Восстановить сессию при запуске приложения.
  Future<void> bootstrap() async {
    _initializing = true;
    notifyListeners();
    try {
      // Ограничиваем время восстановления: если сервер долго не отвечает
      // (офлайн), переходим на сохранённый профиль либо остаёмся без сессии,
      // чтобы сплэш-анимация гарантированно доиграла и не висла.
      _user = await _repository.restore().timeout(_restoreTimeout);
    } on TimeoutException {
      _user = _repository.currentUser;
    } catch (_) {
      _user = null;
    } finally {
      _initializing = false;
    }
    if (_user != null) {
      final alreadyDone = _sync == null || await _sync.isBootstrapped();
      _needsBootstrap = !alreadyDone;
    } else {
      _needsBootstrap = false;
    }
    notifyListeners();
    if (_needsBootstrap) {
      unawaited(_runBootstrap());
    }
  }

  Future<bool> login(String email, String password) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _repository.login(email.trim(), password);
      // Первичную загрузку требуется выполнить только если у пользователя ещё
      // нет локальных данных (bootstrap ранее не завершался). Если кеш и маркер
      // сохранены (после офлайн-выхода), пропускаем bootstrap — работаем с
      // данными последней синхронизации.
      final alreadyDone = _sync == null || await _sync.isBootstrapped();
      _needsBootstrap = !alreadyDone;
      if (_needsBootstrap) {
        unawaited(_runBootstrap());
      }
      return true;
    } catch (e) {
      _error = _friendlyError(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> loginWithBiometrics() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.biometricLogin();
      if (result == null) {
        _busy = false;
        notifyListeners();
        return false;
      }
      _user = result.user;
      final alreadyDone = _sync == null || await _sync.isBootstrapped();
      _needsBootstrap = !alreadyDone;
      if (_needsBootstrap) {
        unawaited(_runBootstrap());
      }
      return true;
    } catch (e) {
      _error = _friendlyError(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  String _friendlyError(Object e) {
    final text = e.toString();
    if (text.startsWith('Bad state: ')) {
      return text.substring('Bad state: '.length);
    }
    return text;
  }

  /// Загрузить полный набор данных для офлайн-работы (экран bootstrap).
  Future<void> _runBootstrap() async {
    final sync = _sync;
    if (sync == null) {
      _needsBootstrap = false;
      notifyListeners();
      return;
    }
    if (_bootstrapping) return;
    _bootstrapping = true;
    _bootstrapError = null;
    _bootstrapProgress = 0;
    _bootstrapStage = 'Подключение к серверу…';
    notifyListeners();
    try {
      await sync.bootstrap(
        onProgress: (stage, progress) {
          _bootstrapStage = stage;
          _bootstrapProgress = progress.clamp(0, 1).toDouble();
          notifyListeners();
        },
      );
      _needsBootstrap = false;
      _bootstrapStage = 'Данные загружены';
      _bootstrapProgress = 1;
    } catch (e) {
      _bootstrapError = e.toString();
    } finally {
      _bootstrapping = false;
      notifyListeners();
    }
  }

  /// Повторить первичную загрузку после ошибки/обрыва связи.
  Future<void> retryBootstrap() => _runBootstrap();

  Future<bool> isBiometricSupported() => _repository.isBiometricSupported();

  Future<bool> enableBiometric() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.enableBiometric();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> disableBiometric() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.disableBiometric();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    _user = null;
    _needsBootstrap = false;
    _bootstrapping = false;
    _bootstrapError = null;
    _bootstrapProgress = 0;
    _bootstrapStage = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
  }

  void _onSessionExpired() {
    _user = null;
    _needsBootstrap = false;
    notifyListeners();
  }
}
