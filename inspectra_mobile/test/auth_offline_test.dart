import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/auth/biometric_service.dart';
import 'package:inspectra_mobile/core/auth/token_storage.dart';
import 'package:inspectra_mobile/core/network/api_client.dart';
import 'package:inspectra_mobile/core/network/api_exception.dart';
import 'package:inspectra_mobile/data/models/token_pair.dart';
import 'package:inspectra_mobile/data/models/user.dart';
import 'package:inspectra_mobile/data/remote/auth_api.dart';
import 'package:inspectra_mobile/data/repositories/auth_repository.dart';
import 'package:inspectra_mobile/features/auth/auth_provider.dart';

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

class _FakeBiometricService extends BiometricService {
  bool available = true;
  bool localResult = true;
  int localCalls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticateLocal() async {
    localCalls++;
    return localResult;
  }

  @override
  Future<String?> authenticateAndSign(String payload) async => 'SIGNATURE';

  @override
  Future<String> getOrCreatePublicKey() async => 'PUBLIC_KEY';

  @override
  Future<void> deleteKey() async {}
}

class _FakeAuthApi extends AuthApi {
  _FakeAuthApi() : super(ApiClient(tokenStorage: TokenStorage()));

  Object? refreshError;
  Completer<TokenPair>? refreshCompleter;
  int refreshCalls = 0;
  Object? challengeError;
  Object? loginError;
  int loginCalls = 0;
  int logoutCalls = 0;

  @override
  Future<TokenPair> login(String email, String password) async {
    loginCalls++;
    if (loginError != null) throw loginError!;
    return TokenPair(
      accessToken: _jwt(DateTime.now().add(const Duration(hours: 1))),
      refreshToken: _jwt(DateTime.now().add(const Duration(days: 7))),
      user: User(
        id: 'user-1',
        email: email,
        fullName: 'Offline User',
        roles: const ['inspector'],
      ),
    );
  }

  @override
  Future<void> biometricRegister(
    String deviceId,
    String publicKey, {
    String deviceType = 'android',
  }) async {}

  @override
  Future<void> logout(String refreshToken) async {
    logoutCalls++;
    throw ApiException('Нет соединения', isNetworkError: true);
  }

  @override
  Future<TokenPair> refresh(String refreshToken) async {
    refreshCalls++;
    if (refreshCompleter != null) return refreshCompleter!.future;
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

  test('restore локально-первый: не обращается к сети и просит фоновый refresh',
      () async {
    await seedSession();
    api.refreshError = ApiException('Нет соединения', isNetworkError: true);

    final user = await repo.restore();

    expect(user, isNotNull);
    expect(user!.id, 'user-1');
    expect(api.refreshCalls, 0);
    expect(repo.needsTokenRefresh, isTrue);

    final refreshed = await repo.refreshSession();

    expect(refreshed, isFalse);
    expect(api.refreshCalls, 1);
    // Токены и профиль сохранены — приложение работает с кэшем.
    expect(storage.refreshToken, isNotNull);
    expect(storage.user?['email'], 'offline@test.com');
  });

  test('401 при refresh очищает сессию', () async {
    await seedSession();
    api.refreshError =
        ApiException('Недействительный refresh-токен', statusCode: 401);

    final user = await repo.restore();
    expect(user, isNotNull);
    expect(repo.needsTokenRefresh, isTrue);

    final refreshed = await repo.refreshSession();

    expect(refreshed, isFalse);
    expect(storage.accessToken, isNull);
    expect(storage.refreshToken, isNull);
    expect(storage.user, isNull);
  });

  test('истёкший refresh-токен офлайн не очищает сессию до ответа сервера',
      () async {
    await seedSession(
      refreshExpiry: DateTime.now().subtract(const Duration(hours: 1)),
    );
    api.refreshError = ApiException('Нет соединения', isNetworkError: true);

    final user = await repo.restore();
    expect(user, isNotNull);
    expect(repo.needsTokenRefresh, isTrue);

    final refreshed = await repo.refreshSession();

    expect(refreshed, isFalse);
    expect(api.refreshCalls, 1);
    expect(storage.refreshToken, isNotNull);
    expect(storage.user?['email'], 'offline@test.com');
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
    expect(repo.needsTokenRefresh, isFalse);
  });

  test('AuthProvider не ждёт фоновый refresh при восстановлении', () async {
    await seedSession();
    api.refreshCompleter = Completer<TokenPair>();
    final provider = AuthProvider(repo);

    await provider.bootstrap().timeout(const Duration(milliseconds: 500));

    expect(provider.initializing, isFalse);
    expect(provider.user?.id, 'user-1');
    expect(provider.needsBootstrap, isFalse);

    api.refreshCompleter!.complete(
      TokenPair(
        accessToken: _jwt(DateTime.now().add(const Duration(hours: 1))),
        refreshToken: _jwt(DateTime.now().add(const Duration(days: 7))),
        user: User(
          id: 'user-1',
          email: 'offline@test.com',
          fullName: 'Обновлённый пользователь',
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(provider.user?.fullName, 'Обновлённый пользователь');
  });

  test('AuthProvider завершает сессию при 401 в фоновом refresh', () async {
    await seedSession();
    api.refreshError =
        ApiException('Недействительный refresh-токен', statusCode: 401);
    final provider = AuthProvider(repo);

    await provider.bootstrap();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(provider.user, isNull);
    expect(provider.needsBootstrap, isFalse);
    expect(storage.accessToken, isNull);
    expect(storage.refreshToken, isNull);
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

  test('офлайн-вход по паролю работает после logout и очистки сессии',
      () async {
    await repo.login('Offline@Test.com', 'secret');
    expect(storage.hasOfflineLogin, isTrue);
    expect(storage.accessToken, isNotNull);

    await repo.logout();
    expect(storage.accessToken, isNull);
    expect(storage.user, isNull);
    expect(storage.isOfflineSession, isFalse);
    expect(storage.hasOfflineLogin, isTrue);

    // После logout приложение не восстанавливает сессию автоматически.
    expect(await repo.restore(), isNull);

    api.loginError = ApiException('Нет соединения', isNetworkError: true);
    final user = await repo.login('offline@test.com', 'secret');

    expect(user.id, 'user-1');
    expect(storage.isOfflineSession, isTrue);
    expect(storage.accessToken, isNull);
    expect(storage.user?['email'], 'Offline@Test.com');

    // Офлайн-сессия переживает перезапуск приложения.
    final reloadedStorage = TokenStorage();
    final reloadedRepo = AuthRepository(
      client: ApiClient(tokenStorage: reloadedStorage),
      storage: reloadedStorage,
      api: api,
    );
    final restored = await reloadedRepo.restore();
    expect(restored?.id, 'user-1');

    // Очистка сессии (например, 401 при refresh) не удаляет офлайн-вход.
    await storage.clear();
    expect(storage.isOfflineSession, isFalse);
    final again = await repo.login('offline@test.com', 'secret');
    expect(again.id, 'user-1');
    expect(storage.isOfflineSession, isTrue);
  });

  test('офлайн-вход по паролю отклоняет неверные данные', () async {
    await repo.login('offline@test.com', 'secret');
    await repo.logout();
    api.loginError = ApiException('Нет соединения', isNetworkError: true);

    await expectLater(
      repo.login('offline@test.com', 'wrong'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Неверный email или пароль'),
        ),
      ),
    );
    await expectLater(
      repo.login('other@test.com', 'secret'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Неверный email или пароль'),
        ),
      ),
    );
  });

  test('биометрический вход офлайн после logout открывает локальную сессию',
      () async {
    final biometric = _FakeBiometricService();
    final biometricRepo = AuthRepository(
      client: ApiClient(tokenStorage: storage),
      storage: storage,
      api: api,
      biometric: biometric,
    );
    await biometricRepo.login('offline@test.com', 'secret');
    await biometricRepo.enableBiometric();
    expect(storage.hasBiometricLogin, isTrue);
    await biometricRepo.logout();
    expect(storage.user, isNull);
    expect(storage.hasOfflineProfile, isTrue);

    api.challengeError = ApiException('Нет соединения', isNetworkError: true);
    final result = await biometricRepo.biometricLogin();

    expect(result?.user.id, 'user-1');
    expect(result?.user.email, 'offline@test.com');
    expect(biometric.localCalls, 1);
    expect(storage.isOfflineSession, isTrue);
    expect(storage.accessToken, isNull);

    // Отмена биометрической проверки не открывает сессию.
    await storage.clear();
    biometric.localResult = false;
    await expectLater(
      biometricRepo.biometricLogin(),
      throwsA(isA<StateError>()),
    );
    expect(storage.isOfflineSession, isFalse);
  });
}
