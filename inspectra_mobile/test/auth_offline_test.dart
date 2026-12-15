import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/auth/token_storage.dart';
import 'package:inspectra_mobile/core/network/api_client.dart';
import 'package:inspectra_mobile/core/network/api_exception.dart';
import 'package:inspectra_mobile/data/models/token_pair.dart';
import 'package:inspectra_mobile/data/models/user.dart';
import 'package:inspectra_mobile/data/remote/auth_api.dart';
import 'package:inspectra_mobile/data/repositories/auth_repository.dart';

String _jwt(DateTime expiry) {
  String enc(Map<String, dynamic> payload) =>
      base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '');
  final header = enc({'alg': 'HS256', 'typ': 'JWT'});
  final body = enc({
    'sub': 'user-1',
    'exp': expiry.millisecondsSinceEpoch ~/ 1000,
  });
  return '$header.$body.signature';
}

class _FakeAuthApi extends AuthApi {
  _FakeAuthApi() : super(ApiClient(tokenStorage: TokenStorage()));

  Object? refreshError;
  int refreshCalls = 0;
  Object? challengeError;
  int logoutCalls = 0;

  @override
  Future<void> logout(String refreshToken) async {
    logoutCalls++;
    throw ApiException('Нет соединения', isNetworkError: true);
  }

  @override
  Future<TokenPair> refresh(String refreshToken) async {
    refreshCalls++;
    if (refreshError != null) throw refreshError!;
    return TokenPair(
      accessToken: _jwt(DateTime.now().add(const Duration(hours: 1))),
      refreshToken: _jwt(DateTime.now().add(const Duration(days: 7))),
      user: User(id: 'user-1', email: 'offline@test.com', fullName: 'Offline'),
    );
  }

  @override
  Future<Map<String, dynamic>> biometricChallenge(String deviceId) async {
    if (challengeError != null) throw challengeError!;
    return {'challenge': 'challenge'};
  }
}

void main() {
  late TokenStorage storage;
  late _FakeAuthApi api;
  late AuthRepository repo;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage();
    await storage.load();
    api = _FakeAuthApi();
    repo = AuthRepository(
      client: ApiClient(tokenStorage: storage),
      storage: storage,
      api: api,
    );
  });

  Future<void> seedSession({DateTime? refreshExpiry}) async {
    await storage.saveTokens(
      accessToken: _jwt(DateTime.now().subtract(const Duration(minutes: 5))),
      refreshToken: _jwt(
        refreshExpiry ?? DateTime.now().add(const Duration(days: 5)),
      ),
      user: User(
        id: 'user-1',
        email: 'offline@test.com',
        fullName: 'Offline User',
        roles: const ['inspector'],
      ).toJson(),
    );
  }

  test('сетевая ошибка refresh не сбрасывает офлайн-сессию', () async {
    await seedSession();
    api.refreshError = ApiException('Нет соединения', isNetworkError: true);

    final user = await repo.restore();

    expect(user, isNotNull);
    expect(user!.id, 'user-1');
    expect(api.refreshCalls, 1);
    // Токены и профиль сохранены — приложение работает с кэшем.
    expect(storage.refreshToken, isNotNull);
    expect(storage.user?['email'], 'offline@test.com');
  });

  test('401 при refresh очищает сессию', () async {
    await seedSession();
    api.refreshError = ApiException('Недействительный refresh-токен', statusCode: 401);

    final user = await repo.restore();

    expect(user, isNull);
    expect(storage.accessToken, isNull);
    expect(storage.refreshToken, isNull);
    expect(storage.user, isNull);
  });

  test('истёкший refresh-токен офлайн завершает сессию', () async {
    await seedSession(
      refreshExpiry: DateTime.now().subtract(const Duration(hours: 1)),
    );
    api.refreshError = ApiException('Нет соединения', isNetworkError: true);

    final user = await repo.restore();

    expect(user, isNull);
    expect(storage.refreshToken, isNull);
    expect(api.refreshCalls, 0);
  });

  test('действующий access-токен восстанавливает сессию без сети', () async {
    await storage.saveTokens(
      accessToken: _jwt(DateTime.now().add(const Duration(hours: 1))),
      refreshToken: _jwt(DateTime.now().add(const Duration(days: 5))),
      user: User(id: 'user-1', email: 'offline@test.com', fullName: 'Offline')
          .toJson(),
    );

    final user = await repo.restore();

    expect(user, isNotNull);
    expect(api.refreshCalls, 0);
  });

  test('выход без сети сразу очищает локальную сессию', () async {
    await seedSession();
    await repo.logout();
    expect(storage.accessToken, isNull);
    expect(storage.refreshToken, isNull);
    expect(storage.user, isNull);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(api.logoutCalls, 1);
  });

  test('биометрический вход без сети сообщает о необходимости связи', () async {
    await storage.saveBiometric('device-1');
    api.challengeError = ApiException('Нет соединения', isNetworkError: true);

    await expectLater(
      repo.biometricLogin(),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('подключение к сети'),
        ),
      ),
    );
  });
}
