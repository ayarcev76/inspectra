import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../network/api_client.dart';

/// Push-уведомления мобильного приложения через Firebase Cloud Messaging.
///
/// Firebase-параметры передаются при сборке через `--dart-define`:
/// FIREBASE_API_KEY, FIREBASE_APP_ID, FIREBASE_MESSAGING_SENDER_ID,
/// FIREBASE_PROJECT_ID. Если они не заданы, сервис работает в выключенном
/// режиме и не мешает запуску приложения.
class PushService {
  PushService(this._api);

  final ApiClient _api;

  /// Глобальный ключ, чтобы показывать foreground-уведомления как SnackBar.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Счётчик полученных foreground-сообщений: по нему экраны обновляют inbox.
  final ValueNotifier<int> foregroundMessageTick = ValueNotifier<int>(0);

  String? _token;
  bool _configured = false;
  bool _initialized = false;

  bool get isConfigured => _configured;
  String? get token => _token;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const appId = String.fromEnvironment('FIREBASE_APP_ID');
    const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

    if (apiKey.isEmpty ||
        appId.isEmpty ||
        senderId.isEmpty ||
        projectId.isEmpty) {
      debugPrint(
        'Push: Firebase не настроен, задайте FIREBASE_* через --dart-define',
      );
      return;
    }

    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          messagingSenderId: senderId,
          projectId: projectId,
        ),
      );
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _token = await messaging.getToken();
      _configured = true;

      messaging.onTokenRefresh.listen((newToken) {
        _token = newToken;
        unawaited(registerForCurrentUser());
      });
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    } catch (e) {
      debugPrint('Push: не удалось инициализировать Firebase: $e');
      _configured = false;
    }
  }

  /// Привязать FCM-токен текущего устройства к авторизованному пользователю.
  Future<void> registerForCurrentUser() async {
    final token = _token;
    if (!_configured || token == null || token.isEmpty) return;
    final platform = Platform.isIOS ? 'ios' : 'android';
    try {
      await _api.send(
        () => _api.dio.post(
          '/push/mobile/register',
          data: {'token': token, 'platform': platform},
        ),
      );
    } catch (e) {
      debugPrint('Push: не удалось зарегистрировать FCM-токен: $e');
    }
  }

  /// Отвязать FCM-токен устройства при выходе из учётной записи.
  Future<void> unregister() async {
    final token = _token;
    if (!_configured || token == null || token.isEmpty) return;
    try {
      await _api
          .send(
            () => _api.dio.delete(
              '/push/mobile/register',
              data: {'token': token},
            ),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Сервер недоступен — токен отвяжется при следующем входе/выходе.
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    foregroundMessageTick.value++;
    _showForegroundMessage(message);
  }

  void _showForegroundMessage(RemoteMessage message) {
    final title = message.notification?.title ?? message.data['title'];
    final body = message.notification?.body ?? message.data['body'];
    final parts = <String>[
      if (title != null && title.toString().isNotEmpty) title.toString(),
      if (body != null && body.toString().isNotEmpty) body.toString(),
    ];
    if (parts.isEmpty) return;
    final messenger = messengerKey.currentState;
    if (messenger == null) return;
    messenger.showSnackBar(SnackBar(content: Text(parts.join(': '))));
  }
}
