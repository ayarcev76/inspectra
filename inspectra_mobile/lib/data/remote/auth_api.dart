import '../../core/network/api_client.dart';
import '../models/token_pair.dart';

/// Эндпоинты аутентификации (`/auth`).
class AuthApi {
  AuthApi(this._client);

  final ApiClient _client;

  Future<TokenPair> login(String email, String password) async {
    final response = await _client.send(() => _client.dio.post(
          '/auth/login',
          data: {'email': email, 'password': password},
        ));
    return TokenPair.fromJson(Map<String, dynamic>.from(response.data));
  }

  Future<TokenPair> refresh(String refreshToken) async {
    final response = await _client.send(() => _client.dio.post(
          '/auth/refresh',
          data: {'refresh_token': refreshToken},
        ));
    return TokenPair.fromJson(Map<String, dynamic>.from(response.data));
  }

  Future<void> logout(String refreshToken) async {
    await _client.send(() => _client.dio.post(
          '/auth/logout',
          data: {'refresh_token': refreshToken},
        ));
  }

  // ── Биометрия ──────────────────────────────────────────────────────

  Future<void> biometricRegister(
    String deviceId,
    String publicKey, {
    String deviceType = 'android',
  }) async {
    await _client.send(() => _client.dio.post(
          '/auth/biometric/register',
          data: {
            'device_id': deviceId,
            'device_type': deviceType,
            'public_key': publicKey,
          },
        ));
  }

  Future<Map<String, dynamic>> biometricChallenge(String deviceId) async {
    final response = await _client.send(() => _client.dio.post(
          '/auth/biometric/challenge',
          data: {'device_id': deviceId},
        ));
    return Map<String, dynamic>.from(response.data);
  }

  Future<TokenPair> biometricLogin(
    String deviceId,
    String challenge,
    String signature,
  ) async {
    final response = await _client.send(() => _client.dio.post(
          '/auth/biometric/login',
          data: {
            'device_id': deviceId,
            'challenge': challenge,
            'signature': signature,
          },
        ));
    return TokenPair.fromJson(Map<String, dynamic>.from(response.data));
  }

  Future<void> biometricRevoke(String deviceId) async {
    await _client.send(
        () => _client.dio.delete('/auth/biometric/devices/$deviceId'));
  }
}
