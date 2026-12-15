import 'dart:async';

import 'package:dio/dio.dart';

import '../auth/token_storage.dart';
import '../config/app_config.dart';
import 'api_exception.dart';

/// HTTP-клиент с добавлением Bearer-токена и авто-refresh при 401.
///
/// Логика refresh повторяет поведение веб-клиента: при истёкшем access-токене
/// выполняется один refresh-запрос, а все параллельные запросы ставятся в очередь
/// и повторяются с новым токеном.
class ApiClient {
  ApiClient({required TokenStorage tokenStorage, Dio? dio})
      : _tokens = tokenStorage,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.baseUrl.value,
                connectTimeout: AppConfig.connectTimeout,
                receiveTimeout: AppConfig.receiveTimeout,
                sendTimeout: AppConfig.sendTimeout,
                headers: {'Content-Type': 'application/json'},
              ),
            ) {
    _dio.options.baseUrl = AppConfig.baseUrl.value;
    AppConfig.baseUrl.addListener(_onBaseUrlChanged);
    _setupInterceptors();
  }

  /// Обновляет базовый URL при изменении настройки в приложении.
  void _onBaseUrlChanged() {
    _dio.options.baseUrl = AppConfig.baseUrl.value;
  }

  final Dio _dio;
  final TokenStorage _tokens;

  Dio get dio => _dio;

  /// Выполнить запрос, преобразуя ошибки Dio в человекочитаемый [ApiException].
  Future<T> send<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Вызывается для обновления токенов. Устанавливается в AuthRepository.
  Future<bool> Function()? onRefreshToken;

  /// Вызывается, когда refresh не удался (нужен выход на экран входа).
  void Function()? onAuthFailed;

  bool _isRefreshing = false;
  final List<_PendingRequest> _pending = [];

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _tokens.accessToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (err, handler) => _handleError(err, handler),
      ),
    );
  }

  Future<void> _handleError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final isAuthEndpoint = options.path.contains('/auth/refresh') ||
        options.path.contains('/auth/login');

    final shouldRetry = err.response?.statusCode == 401 &&
        !isAuthEndpoint &&
        options.extra['retried'] != true;

    if (!shouldRetry) {
      handler.next(err);
      return;
    }

    if (_isRefreshing) {
      final completer = Completer<Response<dynamic>>();
      _pending.add(_PendingRequest(options, completer));
      try {
        final response = await completer.future;
        handler.resolve(response);
      } catch (_) {
        handler.next(err);
      }
      return;
    }

    options.extra['retried'] = true;
    _isRefreshing = true;
    try {
      final refreshed = await onRefreshToken?.call() ?? false;
      if (refreshed) {
        final response = await _retry(options);
        await _flushPending(null);
        handler.resolve(response);
      } else {
        await _flushPending(err);
        // Сессию сбрасываем только если refresh отклонён сервером
        // (токены очищены). При сетевой ошибке оставляем офлайн-сессию.
        final hasRefreshToken =
            _tokens.refreshToken != null && _tokens.refreshToken!.isNotEmpty;
        if (!hasRefreshToken) onAuthFailed?.call();
        handler.next(err);
      }
    } catch (e) {
      await _flushPending(err);
      final hasRefreshToken =
          _tokens.refreshToken != null && _tokens.refreshToken!.isNotEmpty;
      if (!hasRefreshToken) onAuthFailed?.call();
      handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  Future<Response<dynamic>> _retry(RequestOptions options) {
    final token = _tokens.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return _dio.fetch(options);
  }

  Future<void> _flushPending(DioException? error) async {
    final items = List<_PendingRequest>.from(_pending);
    _pending.clear();
    for (final item in items) {
      if (error != null) {
        item.completer.completeError(error);
        continue;
      }
      try {
        final response = await _retry(item.options);
        item.completer.complete(response);
      } catch (e) {
        item.completer.completeError(e);
      }
    }
  }
}

class _PendingRequest {
  _PendingRequest(this.options, this.completer);

  final RequestOptions options;
  final Completer<Response<dynamic>> completer;
}
