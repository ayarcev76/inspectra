import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

import '../../core/auth/biometric_service.dart';
import '../../core/auth/token_storage.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/server_probe_service.dart';
import '../local/app_database.dart';
import '../models/user.dart';
import '../remote/auth_api.dart';

/// Управление сессией: вход, восстановление, refresh, выход.
class AuthRepository {
  AuthRepository({
    required ApiClient client,
    required TokenStorage storage,
    required AuthApi api,
    AppDatabase? db,
    BiometricService? biometric,
    ServerProbeService? serverProbe,
  })  : _client = client,
        _storage = storage,
        _api = api,
        _db = db,
        _probe = serverProbe,
        _biometric = biometric ?? BiometricService() {
    _client.onRefreshToken = refreshSession;
    _client.onAuthFailed = () => onSessionExpired?.call();
  }

  final ApiClient _client;
  final TokenStorage _storage;
  final AuthApi _api;
  final AppDatabase? _db;
  final ServerProbeService? _probe;
  final BiometricService _biometric;
  static const _uuid = Uuid();
  static final Random _secureRandom = Random.secure();

  /// Вызывается при истечении сессии (нужен возврат на экран входа).
  void Function()? onSessionExpired;

  TokenStorage get storage => _storage;

  User? get currentUser {
    final json = _storage.user;
    return json != null ? User.fromJson(json) : null;
  }

  bool get hasSession =>
      _storage.accessToken != null || _storage.isOfflineSession;

  bool get hasOfflineLogin => _storage.hasOfflineLogin;

  bool get canOfflineBiometric =>
      _storage.hasBiometricLogin && _storage.hasOfflineProfile;

  /// Восстановить локальную сессию при старте без обращения к сети.
  ///
  /// Сначала загружается сохранённый профиль и выполняется привязка локальной
  /// БД к пользователю, чтобы приложение могло сразу работать с кэшем.
  /// Обновление access-токена выполняется отдельно в фоне
  /// ([refreshSession] / [needsTokenRefresh]) и не задерживает запуск.
  Future<User?> restore() async {
    await _storage.load();
    if (_storage.isOfflineSession) {
      final profile = _storage.offlineProfile ?? _storage.user;
      final offlineUser = profile != null ? User.fromJson(profile) : null;
      if (offlineUser != null && offlineUser.id.isNotEmpty) {
        await _db?.switchUser(offlineUser.id);
        return offlineUser;
      }
      await _storage.clearOfflineSession();
    }
    final hasAccess = _storage.accessToken != null &&
        _storage.accessToken!.isNotEmpty;
    final hasRefresh = _storage.refreshToken != null &&
        _storage.refreshToken!.isNotEmpty;
    if (!hasAccess && !hasRefresh) return null;

    // Без действующего access-токена и без refresh-токена сессию
    // восстановить невозможно.
    if (!_storage.hasValidAccessToken && !hasRefresh) {
      await _storage.clear();
      return null;
    }

    final user = currentUser;
    if (user == null || user.id.isEmpty) {
      return null;
    }
    await _db?.switchUser(user.id);
    return user;
  }

  /// Нужно ли обновить access-токен в фоне после [restore].
  bool get needsTokenRefresh {
    if (_storage.hasValidAccessToken) return false;
    return _storage.refreshToken != null &&
        _storage.refreshToken!.isNotEmpty;
  }

  Future<User> login(String email, String password) async {
    final trimmedEmail = email.trim();
    final serverAvailable = await _ensureServer();
    if (serverAvailable) {
      try {
        final pair = await _api.login(trimmedEmail, password);
        await _storage.saveTokens(
          accessToken: pair.accessToken,
          refreshToken: pair.refreshToken,
          user: pair.user?.toJson(),
        );
        final user =
            pair.user ?? User(id: '', email: trimmedEmail, fullName: trimmedEmail);
        if (user.id.isNotEmpty) {
          await _db?.switchUser(user.id);
        }
        await _saveOfflineCredentials(trimmedEmail, password);
        return user;
      } on ApiException catch (e) {
        if (!e.isNetworkError) rethrow;
        _probe?.markUnreachable();
      }
    }
    return _offlineLogin(trimmedEmail, password);
  }

  Future<User> _offlineLogin(String email, String password) async {
    if (!_storage.hasOfflineLogin) {
      throw StateError(
        'Нет сохранённых данных для офлайн-входа. Подключитесь к сети и войдите.',
      );
    }
    final normalizedEmail = email.trim().toLowerCase();
    if (_storage.offlineEmail != normalizedEmail ||
        _storage.offlinePasswordSalt == null ||
        _storage.offlinePasswordHash == null) {
      throw StateError('Неверный email или пароль');
    }
    final actualHash = _deriveOfflinePassword(
      password,
      _storage.offlinePasswordSalt!,
      _storage.offlinePasswordIterations,
    );
    if (!_constantTimeEquals(actualHash, _storage.offlinePasswordHash!)) {
      throw StateError('Неверный email или пароль');
    }
    final profile = _storage.offlineProfile;
    if (profile == null) {
      throw StateError('Профиль для офлайн-входа не сохранён');
    }
    final user = User.fromJson(profile);
    if (user.id.isEmpty) {
      throw StateError('Профиль для офлайн-входа не сохранён');
    }
    await _storage.saveOfflineSession(profile);
    await _db?.switchUser(user.id);
    return user;
  }

  Future<void> _saveOfflineCredentials(String email, String password) async {
    final saltBytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    final salt = base64.encode(saltBytes);
    const iterations = TokenStorage.defaultOfflinePasswordIterations;
    final hash = _deriveOfflinePassword(password, salt, iterations);
    await _storage.saveOfflineCredentials(
      email: email,
      salt: salt,
      passwordHash: hash,
      iterations: iterations,
    );
  }

  String _deriveOfflinePassword(
    String password,
    String saltBase64,
    int iterations,
  ) {
    final hmac = Hmac(sha256, utf8.encode(password));
    final salt = base64.decode(saltBase64);
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = List<int>.from(block);
    for (var i = 1; i < iterations; i++) {
      block = hmac.convert(block).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= block[j];
      }
    }
    return base64.encode(result);
  }

  bool _constantTimeEquals(String a, String b) {
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);
    if (aBytes.length != bBytes.length) return false;
    var diff = 0;
    for (var i = 0; i < aBytes.length; i++) {
      diff |= aBytes[i] ^ bBytes[i];
    }
    return diff == 0;
  }

  Future<bool>? _refreshInFlight;

  /// Обновить access-токен. Возвращает true при успехе.
  ///
  /// При отказе сервера (401/403) сессия очищается; при сетевой ошибке или
  /// недоступности сервера — сохраняется для офлайн-работы. Локальная проверка
  /// срока refresh-токена не завершает сессию: окончательное решение принимает
  /// сервер, а офлайн пользователь продолжает работать с кэшем.
  ///
  /// Параллельные вызовы объединяются, чтобы не отправить один и тот же
  /// refresh-токен дважды (ротация токенов на сервере).
  Future<bool> refreshSession() {
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    late final Future<bool> future;
    future = _performRefreshSession().whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
    _refreshInFlight = future;
    return future;
  }

  Future<bool> _performRefreshSession() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return false;
    if (!await _ensureServer()) return false;
    try {
      final pair = await _api.refresh(refreshToken);
      await _storage.saveTokens(
        accessToken: pair.accessToken,
        refreshToken: pair.refreshToken,
        user: pair.user?.toJson(),
      );
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _storage.clear();
      } else if (e.isNetworkError) {
        _probe?.markUnreachable();
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    final refreshToken = _storage.refreshToken;
    // Локально завершаем сессию, но СОХРАНЯЕМ офлайн-кеш и маркер bootstrap
    // (данные последней синхронизации). Благодаря этому повторный вход того
    // же пользователя без сети работает на сохранённых локальных данных, а
    // не застревает на экране загрузки. Данные остаются привязаны к userId и
    // не показываются другому пользователю (очистка выполняется в switchUser
    // при переходе между разными активными сессиями).
    await _storage.clear();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      unawaited(_revokeServerToken(refreshToken));
    }
  }

  Future<void> _revokeServerToken(String refreshToken) async {
    try {
      await _api.logout(refreshToken).timeout(const Duration(seconds: 5));
    } catch (_) {
      // Сервер недоступен — локальная сессия уже завершена.
    }
  }

  // ── Биометрия ──────────────────────────────────────────────────────

  /// Доступен ли биометрический вход с подписью challenge.
  bool get hasBiometricLogin => _storage.hasBiometricLogin;

  /// Поддерживает ли устройство биометрию и аппаратный ключ.
  Future<bool> isBiometricSupported() => _biometric.isAvailable();

  /// Включить биометрический вход: создать аппаратный ключ и зарегистрировать
  /// публичный ключ на сервере. Требует активной сессии.
  Future<void> enableBiometric() async {
    if (!await _biometric.isAvailable()) {
      throw StateError(
        'Биометрия недоступна на устройстве или не настроена в системе',
      );
    }
    final deviceId = _storage.biometricDeviceId ?? _uuid.v4();
    final publicKey = await _biometric.getOrCreatePublicKey();
    await _api.biometricRegister(deviceId, publicKey);
    await _storage.saveBiometric(deviceId);
  }

  /// Отключить биометрический вход: отозвать устройство на сервере и удалить ключ.
  Future<void> disableBiometric() async {
    final deviceId = _storage.biometricDeviceId;
    if (deviceId != null && deviceId.isNotEmpty) {
      try {
        await _api.biometricRevoke(deviceId);
      } catch (_) {
        // Даже если сервер недоступен, локально отключаем вход.
      }
    }
    await _biometric.deleteKey();
    await _storage.clearBiometric();
  }

  /// Вход по биометрии: challenge сервера → подпись ключом устройства → токены.
  ///
  /// Если сервер недоступен, выполняется локальная биометрическая проверка и
  /// открывается офлайн-сессия по сохранённому профилю.
  Future<TokenPairResult?> biometricLogin() async {
    final deviceId = _storage.biometricDeviceId;
    if (!_storage.hasBiometricLogin ||
        deviceId == null ||
        deviceId.isEmpty) {
      throw StateError('Биометрический вход не настроен');
    }
    if (!await _ensureServer()) {
      return _offlineBiometricLogin();
    }
    final Map<String, dynamic> challengeResponse;
    try {
      challengeResponse = await _api.biometricChallenge(deviceId);
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        _probe?.markUnreachable();
        return _offlineBiometricLogin();
      }
      rethrow;
    }
    final challenge = challengeResponse['challenge']?.toString();
    if (challenge == null || challenge.isEmpty) {
      throw StateError('Сервер не выдал challenge');
    }
    final signature = await _biometric.authenticateAndSign(challenge);
    if (signature == null || signature.isEmpty) {
      throw StateError('Биометрическая аутентификация отменена');
    }
    final TokenPairResult pair;
    try {
      final tokenPair =
          await _api.biometricLogin(deviceId, challenge, signature);
      pair = TokenPairResult(
          user: tokenPair.user ?? User(id: '', email: '', fullName: ''));
      await _storage.saveTokens(
        accessToken: tokenPair.accessToken,
        refreshToken: tokenPair.refreshToken,
        user: tokenPair.user?.toJson(),
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        _probe?.markUnreachable();
        // Личность уже подтверждена биометрией — открываем локальную сессию
        // без повторного системного запроса.
        return _offlineBiometricLogin(alreadyAuthenticated: true);
      }
      rethrow;
    }
    final user = pair.user;
    if (user.id.isNotEmpty) {
      await _db?.switchUser(user.id);
    }
    return pair;
  }

  Future<TokenPairResult?> _offlineBiometricLogin({
    bool alreadyAuthenticated = false,
  }) async {
    final profile = _storage.offlineProfile;
    if (profile == null) {
      throw StateError('Для входа по биометрии требуется подключение к сети');
    }
    if (!alreadyAuthenticated) {
      final authenticated = await _biometric.authenticateLocal();
      if (!authenticated) {
        throw StateError('Биометрическая аутентификация отменена');
      }
    }
    final user = User.fromJson(profile);
    if (user.id.isEmpty) {
      throw StateError('Профиль для офлайн-входа не сохранён');
    }
    await _storage.saveOfflineSession(profile);
    await _db?.switchUser(user.id);
    return TokenPairResult(user: user);
  }

  /// Определяет доступный сервер перед сетевым запросом.
  ///
  /// Прозвон объединяет параллельные вызовы, использует сохранённый рабочий
  /// адрес и не повторяет перебор, пока сервер подтверждён живым. Если ни один
  /// адрес не отвечает, baseUrl остаётся прежним и следующий сетевой вызов
  /// завершится сетевой ошибкой (офлайн-режим).
  Future<bool> _ensureServer() async {
    final probe = _probe;
    if (probe == null) return true;
    return await probe.probe() != null;
  }
}

/// Обёртка результата биометрического входа.
class TokenPairResult {
  TokenPairResult({required this.user});
  final User user;
}
