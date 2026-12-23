import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/user.dart';
import '../../data/repositories/auth_repository.dart';
import '../../core/notifications/push_service.dart';
import '../sync/sync_service.dart';

/// Состояние аутентификации и первичной загрузки данных для UI.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository, {SyncService? syncService, PushService? pushService})
      : _sync = syncService,
        _push = pushService {
    _repository.onSessionExpired = _onSessionExpired;
  }

  final AuthRepository _repository;
  final SyncService? _sync;
  final PushService? _push;

  /// Верхний предел ожидания фонового обновления токенов, чтобы оно
  /// не удерживало UI. После таймаута результат всё равно применяется,
  /// когда запрос завершится.
  static const Duration _backgroundRefreshTimeout = Duration(seconds: 5);

  User? _user;
  bool _initializing = true;
  bool _busy = false;
  bool _refreshingSession = false;
  String? _error;

  bool _needsBootstrap = false;
  bool _hasLocalData = false;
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
  bool get hasOfflineLogin => _repository.hasOfflineLogin;
  bool get canOfflineBiometric => _repository.canOfflineBiometric;

  /// Нужна ли первичная загрузка данных перед входом в рабочие экраны.
  bool get needsBootstrap => isAuthenticated && _needsBootstrap;
  /// Есть ли локальный кэш, с которым можно продолжить работу без bootstrap.
  bool get canContinueOffline => isAuthenticated && _hasLocalData;
  bool get bootstrapping => _bootstrapping;
  double get bootstrapProgress => _bootstrapProgress;
  String? get bootstrapStage => _bootstrapStage;
  String? get bootstrapError => _bootstrapError;

  /// Восстановить сессию при запуске приложения.
  ///
  /// Восстановление локально-первое: сохранённый профиль и привязка БД
  /// доступны сразу, без обращения к сети. Обновление токена выполняется
  /// в фоне и не задерживает старт с офлайн-данными.
  Future<void> bootstrap() async {
    _initializing = true;
    notifyListeners();
    try {
      _user = await _repository.restore();
    } catch (_) {
      _user = null;
    } finally {
      _initializing = false;
    }
    if (_user != null) {
      _needsBootstrap = await _computeNeedsBootstrap();
      notifyListeners();
      unawaited(_push?.registerForCurrentUser());
      if (_needsBootstrap) {
        unawaited(_runBootstrap());
      }
      if (_repository.needsTokenRefresh) {
        unawaited(_refreshSessionInBackground());
      }
    } else {
      _needsBootstrap = false;
      _hasLocalData = false;
      notifyListeners();
    }
  }

  /// Определяет, обязательна ли первичная загрузка данных.
  ///
  /// Если bootstrap уже завершён или в локальной БД есть данные предыдущей
  /// синхронизации, пользователь может работать офлайн без экрана bootstrap.
  Future<bool> _computeNeedsBootstrap() async {
    final sync = _sync;
    if (sync == null) {
      _hasLocalData = false;
      return false;
    }
    if (await sync.isBootstrapped()) {
      _hasLocalData = true;
      return false;
    }
    final hasData = await sync.hasLocalData();
    _hasLocalData = hasData;
    return !hasData;
  }

  /// Обновить истёкший access-токен в фоне. При сетевой ошибке сессия
  /// остаётся офлайн-сессией; при отказе сервера (401/403) выполняется выход.
  Future<void> _refreshSessionInBackground() async {
    if (_refreshingSession) return;
    _refreshingSession = true;
    final future = _repository.refreshSession();
    try {
      final refreshed = await future.timeout(_backgroundRefreshTimeout);
      _applyBackgroundRefresh(refreshed);
    } on TimeoutException {
      // Не блокируем UI: применим результат, когда запрос всё же завершится.
      unawaited(
        future.then<void>(
          _applyBackgroundRefresh,
          onError: (Object _) {},
        ),
      );
    } catch (_) {
      // Сетевые ошибки не завершают офлайн-сессию.
    } finally {
      _refreshingSession = false;
    }
  }

  void _applyBackgroundRefresh(bool refreshed) {
    final freshUser = _repository.currentUser;
    if (refreshed) {
      if (freshUser != null && freshUser.id.isNotEmpty && _user != null) {
        _user = freshUser;
        notifyListeners();
      }
      return;
    }
    // refreshSession очищает хранилище только при явном отказе сервера
    // (401/403); при сетевой ошибке сессия и локальные данные сохраняются.
    if (freshUser == null && !_repository.hasSession && _user != null) {
      _onSessionExpired();
    }
  }

  Future<bool> login(String email, String password) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _repository.login(email.trim(), password);
      unawaited(_push?.registerForCurrentUser());
      // Первичную загрузку требуется выполнить только если у пользователя ещё
      // нет локальных данных (bootstrap ранее не завершался). Если кеш
      // сохранён, пропускаем bootstrap — работаем с данными последней
      // синхронизации.
      _needsBootstrap = await _computeNeedsBootstrap();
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
      unawaited(_push?.registerForCurrentUser());
      _needsBootstrap = await _computeNeedsBootstrap();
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
      _hasLocalData = true;
      _bootstrapStage = 'Данные загружены';
      _bootstrapProgress = 1;
    } catch (e) {
      _bootstrapError = e.toString();
      final sync = _sync;
      if (sync != null) {
        _hasLocalData = await sync.hasLocalData();
      }
    } finally {
      _bootstrapping = false;
      notifyListeners();
    }
  }

  /// Повторить первичную загрузку после ошибки/обрыва связи.
  Future<void> retryBootstrap() => _runBootstrap();

  /// Продолжить работу с локальным кэшем, если первичная загрузка недоступна.
  Future<bool> continueOffline() async {
    final sync = _sync;
    final hasMarker = sync != null && await sync.isBootstrapped();
    final hasData = sync != null && await sync.hasLocalData();
    _hasLocalData = hasMarker || hasData;
    if (_user == null || !_hasLocalData) {
      notifyListeners();
      return false;
    }
    _needsBootstrap = false;
    _bootstrapError = null;
    notifyListeners();
    return true;
  }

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
    await _push?.unregister();
    await _repository.logout();
    _user = null;
    _needsBootstrap = false;
    _hasLocalData = false;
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
    _hasLocalData = false;
    notifyListeners();
  }
}
