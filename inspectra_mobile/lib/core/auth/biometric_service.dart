import 'dart:io';

import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Подпись challenge ключом устройства после биометрической аутентификации.
///
/// Приватный ключ ECDSA P-256 генерируется в Android Keystore и никогда не
/// покидает устройство. Ключ требует биометрическую аутентификацию
/// (`setUserAuthenticationRequired(true)`); подпись выполняется только после
/// успешного `LocalAuthentication.authenticate`.
class BiometricService {
  BiometricService({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  static const MethodChannel _channel =
      MethodChannel('com.inspectra.inspectra_mobile/biometric');

  final LocalAuthentication _localAuth;

  Future<bool> isAvailable() async {
    if (!Platform.isAndroid) return false;
    try {
      final supported = await _channel.invokeMethod<bool>('isSupported') ?? false;
      if (!supported) return false;
      final canCheck = await _localAuth.canCheckBiometrics;
      final deviceSupported = await _localAuth.isDeviceSupported();
      return canCheck && deviceSupported;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Получить (или создать) аппаратный ключ и вернуть публичный ключ base64 DER.
  Future<String> getOrCreatePublicKey() async {
    final publicKey = await _channel.invokeMethod<String>('getOrCreateKey');
    if (publicKey == null || publicKey.isEmpty) {
      throw StateError('Не удалось получить публичный ключ устройства');
    }
    return publicKey;
  }

  /// Локальная биометрическая проверка без обращения к серверу.
  ///
  /// Используется для офлайн-входа по сохранённому профилю: достаточно
  /// подтверждения личности на устройстве, серверный challenge не нужен.
  Future<bool> authenticateLocal() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Подтвердите личность для входа в Inspectra',
        biometricOnly: true,
        persistAcrossBackgrounding: false,
      );
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.systemCanceled) {
        return false;
      }
      throw StateError(
        'Биометрическая аутентификация недоступна (${e.code.name})',
      );
    }
  }

  /// Запросить биометрию и подписать payload. Возвращает null, если
  /// пользователь отменил аутентификацию.
  Future<String?> authenticateAndSign(String payload) async {
    final authenticated = await authenticateLocal();
    if (!authenticated) return null;
    try {
      return await _channel.invokeMethod<String>('sign', {'payload': payload});
    } on PlatformException catch (e) {
      if (e.code == 'BIOMETRIC_KEY_ERROR' &&
          (e.message ?? '').toLowerCase().contains('invalidated')) {
        throw StateError(
          'Биометрический ключ сброшен (изменены отпечатки). Включите вход по биометрии заново.',
        );
      }
      rethrow;
    }
  }

  Future<void> deleteKey() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('deleteKey');
    } on PlatformException {
      // Ключ уже удалён или недоступен.
    } on MissingPluginException {
      // Платформа не поддерживает канал.
    }
  }
}
