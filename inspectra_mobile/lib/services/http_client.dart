import 'dart:async';

import 'package:dio/dio.dart';
import 'package:inspectra_mobile/config/app_config.dart';
import 'package:inspectra_mobile/services/storage.dart';

class ApiService {
  static final ApiService _instance = ApiService._();
  
  factory ApiService() => _instance;
  
  static ApiService get instance => _instance;

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _refreshIdKey = 'refresh_id';
  
  late final Dio _dio;
  
  String? _accessToken;
  String? _refreshToken;
  String? _refreshId;
  bool _isRefreshing = false;
  final List<Function(String)> _subscribers = [];

  ApiService._() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      contentType: 'application/json',
      responseType: ResponseType.json,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ));
    print('API base URL: ${_dio.options.baseUrl}');

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (_accessToken != null) {
          options.headers['Authorization'] = 'Bearer $_accessToken';
        }
        return handler.next(options);
      },
      
      onError: (error, handler) async {
        final originalRequest = error.requestOptions;
        
        if (error.response?.statusCode == 401 && 
            !originalRequest.path.contains('/auth/refresh') &&
            originalRequest.extra['_retry'] != true) {
          
          if (_isRefreshing) {
            try {
              final token = await _waitForRefresh();
              if (token != null) {
                originalRequest.headers['Authorization'] = 'Bearer $token';
                originalRequest.extra['_retry'] = true;
                return handler.resolve(await _dio.request(
                  originalRequest.path,
                  options: Options(
                    method: originalRequest.method,
                    headers: originalRequest.headers,
                  ),
                  data: originalRequest.data,
                  queryParameters: originalRequest.queryParameters,
                ));
              }
            } catch (e) {
              return handler.reject(error);
            }
          } else {
            originalRequest.extra['_retry'] = true;
            _isRefreshing = true;
            
            try {
              final newToken = await _refreshAccessToken();
              if (newToken != null) {
                originalRequest.headers['Authorization'] = 'Bearer $newToken';
                originalRequest.extra['_retry'] = true;
                return handler.resolve(await _dio.request(
                  originalRequest.path,
                  options: Options(
                    method: originalRequest.method,
                    headers: originalRequest.headers,
                  ),
                  data: originalRequest.data,
                  queryParameters: originalRequest.queryParameters,
                ));
              } else {
                await _clearTokens();
                return handler.reject(error);
              }
            } catch (e) {
              await _clearTokens();
              return handler.reject(error);
            } finally {
              _isRefreshing = false;
              if (_accessToken != null) {
                _notifySubscribers(_accessToken!);
              }
            }
          }
        }
        
        return handler.next(error);
      },
    ));
  }

  Future<String?> _waitForRefresh() {
    final controller = StreamController<String?>();
    _subscribers.add((token) {
      controller.add(token);
      controller.close();
    });
    return controller.stream.first;
  }

  void _notifySubscribers(String token) {
    for (final subscriber in _subscribers) {
      subscriber(token);
    }
    _subscribers.clear();
  }

  Future<String?> _refreshAccessToken() async {
    try {
      final refreshToken = await Storage.getString(_refreshTokenKey);
      final refreshId = await Storage.getString(_refreshIdKey);
      if (refreshToken == null || refreshId == null) return null;
      
      final response = await _dio.post(
        '/auth/refresh',
        data: {
          'refresh_token': refreshToken,
          'refresh_id': refreshId,
        },
      );
      
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        _accessToken = data['access_token'] as String;
        final newRefreshToken = data['refresh_token'] as String;
        _refreshToken = newRefreshToken;
        _refreshId = data['refresh_id'] as String;
        
        await Storage.setString(_accessTokenKey, _accessToken!);
        await Storage.setString(_refreshTokenKey, newRefreshToken);
        await Storage.setString(_refreshIdKey, _refreshId!);
        
        return _accessToken;
      }
    } catch (e) {
      print('Token refresh failed: $e');
    }
    return null;
  }

  Future<void> _clearTokens() async {
    await Storage.remove(_accessTokenKey);
    await Storage.remove(_refreshTokenKey);
    await Storage.remove(_refreshIdKey);
    _accessToken = null;
    _refreshToken = null;
    _refreshId = null;
  }

  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final url = '${_dio.options.baseUrl}/auth/login';
      print('=== LOGIN REQUEST ===');
      print('Full URL: $url');
      print('Email: $email');
      print('Password length: ${password.length}');
      
      final response = await _dio.post(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );
      
      print('=== LOGIN RESPONSE ===');
      print('Status: ${response.statusCode}');
      print('Data: ${response.data}');
      
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        _accessToken = data['access_token'] as String;
        _refreshToken = data['refresh_token'] as String;
        _refreshId = data['refresh_id'] as String;
        
        await Storage.setString(_accessTokenKey, _accessToken!);
        await Storage.setString(_refreshTokenKey, _refreshToken!);
        await Storage.setString(_refreshIdKey, _refreshId!);
        
        return data;
      }
      return null;
    } on DioException catch (e) {
      print('=== LOGIN DIO ERROR ===');
      print('Type: ${e.type}');
      print('Message: ${e.message}');
      print('Response data: ${e.response?.data}');
      print('Response status: ${e.response?.statusCode}');
      print('Request URL: ${e.requestOptions.uri}');
      return null;
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

  /// Биометрическая регистрация устройства
  Future<bool> registerBiometric(String deviceId) async {
    try {
      final response = await _dio.post(
        '/auth/biometric/register',
        data: {
          'device_id': deviceId,
          'device_type': 'android',
        },
      );
      return response.statusCode == 201;
    } catch (e) {
      print('Biometric register error: $e');
      return false;
    }
  }

  /// Получение challenge для биометрической авторизации
  Future<String?> getBiometricChallenge(String deviceId) async {
    try {
      final response = await _dio.post(
        '/auth/biometric/challenge',
        data: {'device_id': deviceId},
      );
      if (response.statusCode == 200) {
        return (response.data as Map<String, dynamic>)['challenge'] as String;
      }
      return null;
    } catch (e) {
      print('Biometric challenge error: $e');
      return null;
    }
  }

  /// Биометрическая авторизация
  Future<Map<String, dynamic>?> biometricLogin(String deviceId, int timestamp) async {
    try {
      final response = await _dio.post(
        '/auth/biometric/login',
        data: {
          'device_id': deviceId,
          'timestamp': timestamp,
        },
      );
      
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        _accessToken = data['access_token'] as String;
        _refreshToken = data['refresh_token'] as String;
        _refreshId = data['refresh_id'] as String;
        
        await Storage.setString(_accessTokenKey, _accessToken!);
        await Storage.setString(_refreshTokenKey, _refreshToken!);
        await Storage.setString(_refreshIdKey, _refreshId!);
        
        return data;
      }
      return null;
    } catch (e) {
      print('Biometric login error: $e');
      return null;
    }
  }

  Future<void> logout() async {
    try {
      if (_refreshToken != null && _refreshId != null) {
        await _dio.post(
          '/auth/logout',
          data: {
            'refresh_token': _refreshToken,
            'refresh_id': _refreshId,
          },
        );
      }
    } catch (e) {
      print('Logout error: $e');
    }
    await _clearTokens();
  }

  Future<void> loadTokens() async {
    try {
      _accessToken = await Storage.getString(_accessTokenKey);
      _refreshToken = await Storage.getString(_refreshTokenKey);
      _refreshId = await Storage.getString(_refreshIdKey);
    } catch (e) {
      print('Failed to load tokens: $e');
    }
  }

  /// Проверка доступности сервера
  Future<bool> checkServerAvailable() async {
    try {
      // Пробуем короткий запрос к health endpoint
      final response = await get('/health');
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  bool get isAuthenticated => _accessToken != null;
  String? get accessToken => _accessToken;

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) =>
    _dio.get(path, queryParameters: queryParameters);
  Future<Response> post(String path, {dynamic data}) =>
    _dio.post(path, data: data);
  Future<Response> put(String path, {dynamic data}) =>
    _dio.put(path, data: data);
  Future<Response> patch(String path, {dynamic data}) =>
    _dio.patch(path, data: data);
  Future<Response> delete(String path) =>
    _dio.delete(path);
}
