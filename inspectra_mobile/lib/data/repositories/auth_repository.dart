import 'package:uuid/uuid.dart';

import '../../core/auth/biometric_service.dart';
import '../../core/auth/token_storage.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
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
  })  : _client = client,
        _storage = storage,
        _api = api,
        _db = db,
        _biometric = biometric ?? BiometricService() {
    _client.onRefreshToken = refreshSession;
    _client.onAuthFailed = () => onSessionExpired?.call();
  }

  final ApiClient _client;
  final TokenStorage _storage;
  final AuthApi _api;
  final AppDatabase? _db;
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
  Future<User?> restore() async {
    await _storage.load();
    final savedUrl = _storage.apiBaseUrl;
    if (savedUrl != null && savedUrl.isNotEmpty) {
      AppConfig.baseUrl.value = savedUrl;
    }
    if (_storage.accessToken == null) return null;

    if (!_storage.hasValidAccessToken) {
      final ok = await refreshSession();
      if (!ok) return null;
    }
    final user = currentUser;
    if (user != null && user.id.isNotEmpty) {
      await _db?.switchUser(user.id);
    }
    return user;
  }

  Future<User> login(String email, String password) async {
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
  Future<bool> refreshSession() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final pair = await _api.refresh(refreshToken);
      await _storage.saveTokens(
        accessToken: pair.accessToken,
        refreshToken: pair.refreshToken,
        user: pair.user?.toJson(),
      );
      return true;
    } catch (_) {
      await _storage.clear();
      return false;
    }
  }

  Future<void> logout() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken != null) {
      try {
        await _api.logout(refreshToken);
      } catch (_) {
        // Игнорируем — главное очистить локальную сессию.
      }
    }
    // При выходе очищаем локальные данные пользователя (ответы, фото, кэш).
    await _db?.clearCurrentUser();
    await _storage.clear();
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
    final challengeResponse = await _api.biometricChallenge(deviceId);
    final challenge = challengeResponse['challenge']?.toString();
    if (challenge == null || challenge.isEmpty) {
      throw StateError('Сервер не выдал challenge');
    }
    final signature = await _biometric.authenticateAndSign(challenge);
    if (signature == null || signature.isEmpty) {
      throw StateError('Биометрическая аутентификация отменена');
    }
    final pair = await _api.biometricLogin(deviceId, challenge, signature);
    await _storage.saveTokens(
      accessToken: pair.accessToken,
      refreshToken: pair.refreshToken,
      user: pair.user?.toJson(),
    );
    final user = pair.user ?? User(id: '', email: '', fullName: '');
    if (user.id.isNotEmpty) {
      await _db?.switchUser(user.id);
    }
    return TokenPairResult(user: user);
  }
}

/// Обёртка результата биометрического входа.
class TokenPairResult {
  TokenPairResult({required this.user});
  final User user;
}
