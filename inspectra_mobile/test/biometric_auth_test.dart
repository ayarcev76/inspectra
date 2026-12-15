import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/auth/biometric_service.dart';
import 'package:inspectra_mobile/core/auth/token_storage.dart';
import 'package:inspectra_mobile/core/network/api_client.dart';
import 'package:inspectra_mobile/data/models/token_pair.dart';
import 'package:inspectra_mobile/data/models/user.dart';
import 'package:inspectra_mobile/data/remote/auth_api.dart';
import 'package:inspectra_mobile/data/repositories/auth_repository.dart';

class _FakeAuthApi extends AuthApi {
  _FakeAuthApi() : super(ApiClient(tokenStorage: TokenStorage()));

  String? registeredDeviceId;
  String? registeredPublicKey;
  String? revokedDeviceId;
  String? challengeDeviceId;
  String? loginDeviceId;
  String? loginChallenge;
  String? loginSignature;

  @override
  Future<void> biometricRegister(
    String deviceId,
    String publicKey, {
    String deviceType = 'android',
  }) async {
    registeredDeviceId = deviceId;
    registeredPublicKey = publicKey;
  }

  @override
  Future<Map<String, dynamic>> biometricChallenge(String deviceId) async {
    challengeDeviceId = deviceId;
    return {
      'challenge': 'inspectra-biometric-v1:$deviceId:nonce',
      'expires_in': 60,
    };
  }

  @override
  Future<TokenPair> biometricLogin(
    String deviceId,
    String challenge,
    String signature,
  ) async {
    loginDeviceId = deviceId;
    loginChallenge = challenge;
    loginSignature = signature;
    return TokenPair(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      user: User(
        id: 'user-1',
        email: 'bio@test.com',
        fullName: 'Bio User',
        roles: const ['inspector'],
      ),
    );
  }

  @override
  Future<void> biometricRevoke(String deviceId) async {
    revokedDeviceId = deviceId;
  }
}

class _FakeBiometricService extends BiometricService {
  bool available = true;
  String publicKey = 'PUBLIC_KEY_BASE64';
  String? signature = 'SIGNATURE_BASE64';
  bool deleted = false;
  int signCalls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String> getOrCreatePublicKey() async => publicKey;

  @override
  Future<String?> authenticateAndSign(String payload) async {
    signCalls++;
    return signature;
  }

  @override
  Future<void> deleteKey() async {
    deleted = true;
  }
}

void main() {
  late TokenStorage storage;
  late _FakeAuthApi api;
  late _FakeBiometricService biometric;
  late AuthRepository repo;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage();
    await storage.load();
    api = _FakeAuthApi();
    biometric = _FakeBiometricService();
    repo = AuthRepository(
      client: ApiClient(tokenStorage: storage),
      storage: storage,
      api: api,
      biometric: biometric,
    );
  });

  test('enableBiometric создаёт ключ и регистрирует публичный ключ', () async {
    await repo.enableBiometric();

    expect(api.registeredPublicKey, 'PUBLIC_KEY_BASE64');
    expect(api.registeredDeviceId, isNotNull);
    expect(storage.hasBiometricLogin, isTrue);
    expect(storage.biometricDeviceId, api.registeredDeviceId);
  });

  test('enableBiometric отклоняется, если биометрия недоступна', () async {
    biometric.available = false;
    await expectLater(repo.enableBiometric(), throwsA(isA<StateError>()));
    expect(api.registeredDeviceId, isNull);
    expect(storage.hasBiometricLogin, isFalse);
  });

  test('biometricLogin получает challenge, подписывает и сохраняет токены',
      () async {
    await repo.enableBiometric();
    final result = await repo.biometricLogin();

    expect(result, isNotNull);
    expect(result!.user.email, 'bio@test.com');
    expect(api.challengeDeviceId, api.registeredDeviceId);
    expect(api.loginDeviceId, api.registeredDeviceId);
    expect(
      api.loginChallenge,
      'inspectra-biometric-v1:${api.registeredDeviceId}:nonce',
    );
    expect(api.loginSignature, 'SIGNATURE_BASE64');
    expect(storage.accessToken, 'access-token');
    expect(storage.refreshToken, 'refresh-token');
    expect(biometric.signCalls, 1);
  });

  test('biometricLogin не отправляет запрос, если пользователь отменил',
      () async {
    await repo.enableBiometric();
    biometric.signature = null;
    await expectLater(repo.biometricLogin(), throwsA(isA<StateError>()));
    expect(api.loginSignature, isNull);
    expect(storage.accessToken, isNull);
  });

  test('disableBiometric отзывает устройство и удаляет ключ', () async {
    await repo.enableBiometric();
    final deviceId = storage.biometricDeviceId;
    await repo.disableBiometric();

    expect(api.revokedDeviceId, deviceId);
    expect(biometric.deleted, isTrue);
    expect(storage.hasBiometricLogin, isFalse);
    expect(storage.biometricDeviceId, isNull);
  });
}
