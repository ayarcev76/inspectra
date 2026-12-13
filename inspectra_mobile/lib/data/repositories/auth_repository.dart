import '../../core/auth/token_storage.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../models/user.dart';
import '../remote/auth_api.dart';

/// Управление сессией: вход, восстановление, refresh, выход.
class AuthRepository {
  AuthRepository({
    required ApiClient client,
    required TokenStorage storage,
    required AuthApi api,
  })  : _client = client,
        _storage = storage,
        _api = api {
    _client.onRefreshToken = refreshSession;
    _client.onAuthFailed = () => onSessionExpired?.call();
  }

  final ApiClient _client;
  final TokenStorage _storage;
  final AuthApi _api;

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
    return currentUser;
  }

  Future<User> login(String email, String password) async {
    final pair = await _api.login(email, password);
    await _storage.saveTokens(
      accessToken: pair.accessToken,
      refreshToken: pair.refreshToken,
      user: pair.user?.toJson(),
    );
    return pair.user ?? User(id: '', email: email, fullName: email);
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
    await _storage.clear();
  }

  // ── Биометрия ──────────────────────────────────────────────────────

  Future<void> registerBiometric(String deviceId) =>
      _api.biometricRegister(deviceId);

  Future<TokenPairResult> biometricLogin(String deviceId) async {
    final challenge = await _api.biometricChallenge(deviceId);
    final timestamp = (challenge['timestamp'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final pair = await _api.biometricLogin(deviceId, timestamp);
    await _storage.saveTokens(
      accessToken: pair.accessToken,
      refreshToken: pair.refreshToken,
      user: pair.user?.toJson(),
    );
    return TokenPairResult(
      user: pair.user ?? User(id: '', email: '', fullName: ''),
    );
  }
}

/// Обёртка результата биометрического входа.
class TokenPairResult {
  TokenPairResult({required this.user});
  final User user;
}
