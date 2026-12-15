import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Защищённое хранилище токенов и профиля пользователя.
///
/// Access-токен короткоживущий (15 мин), поэтому храним также время истечения,
/// извлечённое из JWT, чтобы не делать лишних запросов.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _kAccessToken = 'access_token';
  static const _kRefreshToken = 'refresh_token';
  static const _kAccessExpiry = 'access_expiry';
  static const _kUser = 'user_json';
  static const _kApiBaseUrl = 'api_base_url';
  static const _kBiometricDeviceId = 'biometric_device_id';
  static const _kBiometricEnabled = 'biometric_enabled';

  String? _cachedAccessToken;
  String? _cachedRefreshToken;
  DateTime? _cachedAccessExpiry;
  Map<String, dynamic>? _cachedUser;
  String? _cachedApiBaseUrl;
  String? _cachedBiometricDeviceId;
  bool _cachedBiometricEnabled = false;

  String? get accessToken => _cachedAccessToken;
  String? get refreshToken => _cachedRefreshToken;
  Map<String, dynamic>? get user => _cachedUser;

  String? get biometricDeviceId => _cachedBiometricDeviceId;
  bool get biometricEnabled => _cachedBiometricEnabled;

  /// Включён ли биометрический вход на этом устройстве.
  bool get hasBiometricLogin =>
      _cachedBiometricEnabled &&
      _cachedBiometricDeviceId != null &&
      _cachedBiometricDeviceId!.isNotEmpty;

  Future<void> saveBiometric(String deviceId) async {
    _cachedBiometricDeviceId = deviceId;
    _cachedBiometricEnabled = true;
    await _storage.write(key: _kBiometricDeviceId, value: deviceId);
    await _storage.write(key: _kBiometricEnabled, value: 'true');
  }

  Future<void> clearBiometric() async {
    _cachedBiometricDeviceId = null;
    _cachedBiometricEnabled = false;
    await _storage.delete(key: _kBiometricDeviceId);
    await _storage.delete(key: _kBiometricEnabled);
  }

  /// Сохранённый пользователем адрес бэкенда (переопределяет значение сборки).
  String? get apiBaseUrl => _cachedApiBaseUrl;

  /// Access-токен считается валидным, если он есть и не истекает в течение минуты.
  bool get hasValidAccessToken {
    final token = _cachedAccessToken;
    final expiry = _cachedAccessExpiry;
    if (token == null || token.isEmpty) return false;
    if (expiry == null) return true;
    return expiry.isAfter(DateTime.now().add(const Duration(minutes: 1)));
  }

  /// Истёк ли refresh-токен (по claim `exp`). Неизвестный формат — false.
  bool get isRefreshTokenExpired {
    final token = _cachedRefreshToken;
    if (token == null || token.isEmpty) return false;
    final expiry = _extractExpiry(token);
    if (expiry == null) return false;
    return !expiry.isAfter(DateTime.now());
  }

  /// Загрузить сохранённую сессию в память при старте приложения.
  Future<void> load() async {
    _cachedAccessToken = await _storage.read(key: _kAccessToken);
    _cachedRefreshToken = await _storage.read(key: _kRefreshToken);
    final expiryRaw = await _storage.read(key: _kAccessExpiry);
    _cachedAccessExpiry =
        expiryRaw != null ? DateTime.tryParse(expiryRaw) : null;
    final userRaw = await _storage.read(key: _kUser);
    if (userRaw != null) {
      try {
        _cachedUser = jsonDecode(userRaw) as Map<String, dynamic>;
      } catch (_) {
        _cachedUser = null;
      }
    }
    _cachedApiBaseUrl = await _storage.read(key: _kApiBaseUrl);
    _cachedBiometricDeviceId = await _storage.read(key: _kBiometricDeviceId);
    _cachedBiometricEnabled =
        (await _storage.read(key: _kBiometricEnabled)) == 'true';
  }

  /// Сохранить адрес бэкенда (переопределяет значение сборки).
  Future<void> saveApiBaseUrl(String url) async {
    _cachedApiBaseUrl = url;
    await _storage.write(key: _kApiBaseUrl, value: url);
  }

  /// Сбросить адрес бэкенда к значению сборки.
  Future<void> clearApiBaseUrl() async {
    _cachedApiBaseUrl = null;
    await _storage.delete(key: _kApiBaseUrl);
  }

  /// Сохранить токены (и, опционально, профиль пользователя).
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    Map<String, dynamic>? user,
  }) async {
    _cachedAccessToken = accessToken;
    _cachedRefreshToken = refreshToken;
    _cachedAccessExpiry = _extractExpiry(accessToken);

    await _storage.write(key: _kAccessToken, value: accessToken);
    await _storage.write(key: _kRefreshToken, value: refreshToken);
    if (_cachedAccessExpiry != null) {
      await _storage.write(
        key: _kAccessExpiry,
        value: _cachedAccessExpiry!.toIso8601String(),
      );
    }
    if (user != null) {
      _cachedUser = user;
      await _storage.write(key: _kUser, value: jsonEncode(user));
    }
  }

  /// Обновить только access-токен (после refresh).
  Future<void> updateAccessToken(String accessToken, {String? refreshToken}) async {
    _cachedAccessToken = accessToken;
    _cachedAccessExpiry = _extractExpiry(accessToken);
    await _storage.write(key: _kAccessToken, value: accessToken);
    if (refreshToken != null) {
      _cachedRefreshToken = refreshToken;
      await _storage.write(key: _kRefreshToken, value: refreshToken);
    }
    if (_cachedAccessExpiry != null) {
      await _storage.write(
        key: _kAccessExpiry,
        value: _cachedAccessExpiry!.toIso8601String(),
      );
    }
  }

  /// Очистить сессию.
  Future<void> clear() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    _cachedAccessExpiry = null;
    _cachedUser = null;
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kRefreshToken);
    await _storage.delete(key: _kAccessExpiry);
    await _storage.delete(key: _kUser);
  }

  /// Извлечь `exp` из JWT-токена (секунды → DateTime).
  DateTime? _extractExpiry(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final map = jsonDecode(payload) as Map<String, dynamic>;
      final exp = map['exp'];
      if (exp is int) {
        return DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      }
    } catch (_) {
      // Некорректный токен — не критично, валидность проверит сервер.
    }
    return null;
  }
}
