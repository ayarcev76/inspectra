import 'dart:async';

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

  /// Вызывается при истечении сессии (нужен возврат на экран входа).
  void Function()? onSessionExpired;

  TokenStorage get storage => _storage;

  User? get currentUser {
    final json = _storage.user;
    return json != null ? User.fromJson(json) : null;
  }

  bool get hasSession => _storage.accessToken != null;

  /// Восстановить сессию при старте. Возвращает пользователя или null.
  ///
  /// При сетевой ошибке refresh сессия не очищается: пользователь может
  /// продолжать работу с локальными данными до появления связи.
  Future<User?> restore() async {
    await _storage.load();
    if (_storage.accessToken == null && _storage.refreshToken == null) {
      return null;
    }

    if (!_storage.hasValidAccessToken) {
      final ok = await refreshSession();
      if (!ok) {
        // refreshSession очищает хранилище только при отказе сервера
        // (401/403) или отсутствии refresh-токена.
        final hasRefresh = _storage.refreshToken != null &&
            _storage.refreshToken!.isNotEmpty;
        if (!hasRefresh) return null;
        if (_storage.isRefreshTokenExpired) {
          await _storage.clear();
          return null;
        }
        // Нет сети — продолжаем офлайн с сохранённым профилем.
      }
    }
    final user = currentUser;
    if (user != null && user.id.isNotEmpty) {
      await _db?.switchUser(user.id);
    }
    return user;
  }

  Future<User> login(String email, String password) async {
    await _ensureServer();
    final pair = await _api.login(email, password);
    await _storage.saveTokens(
      accessToken: pair.accessToken,
      refreshToken: pair.refreshToken,
      user: pair.user?.toJson(),
    );
    final user = pair.user ?? User(id: '', email: email, fullName: email);
    if (user.id.isNotEmpty) {
      await _db?.switchUser(user.id);
    }
    return user;
  }

  /// Обновить access-токен. Возвращает true при успехе.
  ///
  /// При отказе сервера (401/403) или истёкшем refresh-токене сессия
  /// очищается; при сетевой ошибке/недоступности сервера — сохраняется.
  Future<bool> refreshSession() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return false;
    if (_storage.isRefreshTokenExpired) {
      await _storage.clear();
      return false;
    }
    await _ensureServer();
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
  Future<TokenPairResult?> biometricLogin() async {
    final deviceId = _storage.biometricDeviceId;
    if (!_storage.hasBiometricLogin ||
        deviceId == null ||
        deviceId.isEmpty) {
      throw StateError('Биометрический вход не настроен');
    }
    final Map<String, dynamic> challengeResponse;
    try {
      challengeResponse = await _api.biometricChallenge(deviceId);
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        throw StateError(
          'Для входа по биометрии требуется подключение к сети',
        );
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
      pair = TokenPairResult(user: tokenPair.user ?? User(id: '', email: '', fullName: ''));
      await _storage.saveTokens(
        accessToken: tokenPair.accessToken,
        refreshToken: tokenPair.refreshToken,
        user: tokenPair.user?.toJson(),
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        throw StateError(
          'Для входа по биометрии требуется подключение к сети',
        );
      }
      rethrow;
    }
    final user = pair.user;
    if (user.id.isNotEmpty) {
      await _db?.switchUser(user.id);
    }
    return pair;
  }

  /// Определяет доступный сервер перед сетевым запросом.
  ///
  /// Если сервер уже выбран (baseUrl указывает на живой адрес) — повторный
  /// прозвон не выполняется. Если ни один адрес из списка не отвечает,
  /// baseUrl остаётся прежним и следующий сетевой вызов завершится сетевой
  /// ошибкой (офлайн-режим).
  Future<void> _ensureServer() async {
    await _probe?.probe();
  }
}

/// Обёртка результата биометрического входа.
class TokenPairResult {
  TokenPairResult({required this.user});
  final User user;
}
