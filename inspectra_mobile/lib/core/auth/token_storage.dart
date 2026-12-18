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
  static const _kBiometricDeviceId = 'biometric_device_id';
  static const _kBiometricEnabled = 'biometric_enabled';
  static const _kOfflineEmail = 'offline_email';
  static const _kOfflineSalt = 'offline_password_salt';
  static const _kOfflineHash = 'offline_password_hash';
  static const _kOfflineIterations = 'offline_password_iterations';
  static const _kOfflineProfile = 'offline_profile_json';
  static const _kOfflineSession = 'offline_session';

  static const int defaultOfflinePasswordIterations = 10000;

  String? _cachedAccessToken;
  String? _cachedRefreshToken;
  DateTime? _cachedAccessExpiry;
  Map<String, dynamic>? _cachedUser;
  String? _cachedBiometricDeviceId;
  bool _cachedBiometricEnabled = false;
  String? _cachedOfflineEmail;
  String? _cachedOfflineSalt;
  String? _cachedOfflineHash;
  int _cachedOfflineIterations = defaultOfflinePasswordIterations;
  Map<String, dynamic>? _cachedOfflineProfile;
  bool _cachedOfflineSession = false;

  String? get accessToken => _cachedAccessToken;
  String? get refreshToken => _cachedRefreshToken;
  Map<String, dynamic>? get user => _cachedUser;

  String? get biometricDeviceId => _cachedBiometricDeviceId;
  bool get biometricEnabled => _cachedBiometricEnabled;

  String? get offlineEmail => _cachedOfflineEmail;
  String? get offlinePasswordSalt => _cachedOfflineSalt;
  String? get offlinePasswordHash => _cachedOfflineHash;
  int get offlinePasswordIterations => _cachedOfflineIterations;
  Map<String, dynamic>? get offlineProfile => _cachedOfflineProfile;
  bool get isOfflineSession => _cachedOfflineSession;

  /// Есть ли сохранённые данные для офлайн-входа по паролю.
  bool get hasOfflineLogin =>
      (_cachedOfflineEmail ?? '').isNotEmpty &&
      (_cachedOfflineSalt ?? '').isNotEmpty &&
      (_cachedOfflineHash ?? '').isNotEmpty &&
      _cachedOfflineProfile != null;

  /// Включён ли биометрический вход на этом устройстве.
  bool get hasBiometricLogin =>
      _cachedBiometricEnabled &&
      _cachedBiometricDeviceId != null &&
      _cachedBiometricDeviceId!.isNotEmpty;

  /// Есть ли локальный профиль для офлайн-биометрического входа.
  bool get hasOfflineProfile => _cachedOfflineProfile != null;

  Future<void> saveOfflineCredentials({
    required String email,
    required String salt,
    required String passwordHash,
    int iterations = defaultOfflinePasswordIterations,
  }) async {
    final normalized = email.trim().toLowerCase();
    _cachedOfflineEmail = normalized;
    _cachedOfflineSalt = salt;
    _cachedOfflineHash = passwordHash;
    _cachedOfflineIterations = iterations;
    await _storage.write(key: _kOfflineEmail, value: normalized);
    await _storage.write(key: _kOfflineSalt, value: salt);
    await _storage.write(key: _kOfflineHash, value: passwordHash);
    await _storage.write(
      key: _kOfflineIterations,
      value: iterations.toString(),
    );
  }

  /// Сохранить локальный профиль и открыть офлайн-сессию без токенов.
  Future<void> saveOfflineSession(Map<String, dynamic> user) async {
    _cachedUser = user;
    _cachedOfflineProfile = user;
    _cachedOfflineSession = true;
    await _storage.write(key: _kUser, value: jsonEncode(user));
    await _storage.write(key: _kOfflineProfile, value: jsonEncode(user));
    await _storage.write(key: _kOfflineSession, value: 'true');
  }

  Future<void> clearOfflineSession() async {
    _cachedOfflineSession = false;
    await _storage.delete(key: _kOfflineSession);
  }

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
    _cachedBiometricDeviceId = await _storage.read(key: _kBiometricDeviceId);
    _cachedBiometricEnabled =
        (await _storage.read(key: _kBiometricEnabled)) == 'true';
    _cachedOfflineEmail = await _storage.read(key: _kOfflineEmail);
    _cachedOfflineSalt = await _storage.read(key: _kOfflineSalt);
    _cachedOfflineHash = await _storage.read(key: _kOfflineHash);
    final iterationsRaw = await _storage.read(key: _kOfflineIterations);
    _cachedOfflineIterations =
        int.tryParse(iterationsRaw ?? '') ?? defaultOfflinePasswordIterations;
    final offlineProfileRaw = await _storage.read(key: _kOfflineProfile);
    if (offlineProfileRaw != null) {
      try {
        _cachedOfflineProfile =
            jsonDecode(offlineProfileRaw) as Map<String, dynamic>;
      } catch (_) {
        _cachedOfflineProfile = null;
      }
    }
    _cachedOfflineSession =
        (await _storage.read(key: _kOfflineSession)) == 'true';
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
    if (_cachedOfflineSession) {
      _cachedOfflineSession = false;
      await _storage.delete(key: _kOfflineSession);
    }
    if (user != null) {
      _cachedUser = user;
      _cachedOfflineProfile = user;
      await _storage.write(key: _kUser, value: jsonEncode(user));
      await _storage.write(key: _kOfflineProfile, value: jsonEncode(user));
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

  /// Очистить сессию (офлайн-профиль, верификатор и биометрия сохраняются).
  Future<void> clear() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    _cachedAccessExpiry = null;
    _cachedUser = null;
    _cachedOfflineSession = false;
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kRefreshToken);
    await _storage.delete(key: _kAccessExpiry);
    await _storage.delete(key: _kUser);
    await _storage.delete(key: _kOfflineSession);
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
