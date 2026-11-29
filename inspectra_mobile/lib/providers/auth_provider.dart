import 'package:flutter/foundation.dart';
import 'package:inspectra_mobile/services/http_client.dart';
import 'package:inspectra_mobile/services/biometric_auth.dart';
import 'package:inspectra_mobile/services/storage.dart';
import 'package:inspectra_mobile/models/auth_models.dart';
import 'package:uuid/uuid.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService.instance;
  
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isOffline = false;
  bool _isBiometricAvailable = false;
  bool _isBiometricRegistered = false;
  String? _deviceId;
  bool _serverAvailable = false;
  String? _serverStatusText;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _apiService.isAuthenticated;
  bool get isOffline => _isOffline;
  String? get accessToken => _apiService.accessToken;
  bool get isBiometricAvailable => _isBiometricAvailable;
  bool get isBiometricRegistered => _isBiometricRegistered;
  String? get deviceId => _deviceId;
  bool get serverAvailable => _serverAvailable;
  String? get serverStatusText => _serverStatusText;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    await _apiService.loadTokens();
    if (_apiService.isAuthenticated) {
      _isOffline = false;
    }
    // Проверяем доступность сервера
    await checkServerAvailability();
    // Проверяем биометрию
    await _checkBiometric();
    // Загружаем deviceId
    _deviceId = await Storage.getString('device_id');
    if (_deviceId == null || _deviceId!.isEmpty) {
      _deviceId = const Uuid().v4();
      await Storage.setString('device_id', _deviceId!);
    }
    // Проверяем, зарегистрировано ли устройство
    _isBiometricRegistered = await Storage.getString('biometric_registered') != null;
    notifyListeners();
  }

  Future<void> _checkBiometric() async {
    try {
      final available = await BiometricAuth.isBiometricAvailable();
      final enrolled = await BiometricAuth.isBiometricEnrolled();
      _isBiometricAvailable = available && enrolled;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Biometric check error: $e');
      }
    }
  }

  /// Проверка доступности сервера
  Future<void> checkServerAvailability() async {
    try {
      final available = await _apiService.checkServerAvailable();
      _serverAvailable = available;
      _serverStatusText = available ? 'Сервер доступен' : 'Сервер недоступен';
      notifyListeners();
    } catch (e) {
      _serverAvailable = false;
      _serverStatusText = 'Ошибка подключения';
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.login(email, password);

      if (result != null && result['user'] != null) {
        _user = User.fromJson(result['user']);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Неверный email или пароль';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _isLoading = false;
      if (kDebugMode) {
        print('Login exception: $e');
      }
      
      if (e.toString().contains('Connection') || 
          e.toString().contains('Socket') ||
          e.toString().contains('No internet')) {
        _errorMessage = 'Нет подключения к сети. Проверьте WiFi.';
        _isOffline = true;
      } else {
        _errorMessage = 'Ошибка авторизации: ${e.toString()}';
      }
      
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _apiService.logout();
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void checkNetworkStatus(bool connected) {
    _isOffline = !connected;
    if (connected && _isOffline) {
      _isOffline = false;
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> refreshApiClient() async {
    await _apiService.loadTokens();
    notifyListeners();
  }

  Future<bool> validateToken() async {
    try {
      final response = await _apiService.get('/users/me');
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Биометрическая авторизация
  Future<bool> biometricLogin() async {
    if (_deviceId == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Получаем challenge с сервера
      final challenge = await _apiService.getBiometricChallenge(_deviceId!);
      if (challenge == null) {
        _errorMessage = 'Не удалось получить challenge';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Запоминаем время начала биометрической проверки
      final biometricStartTime = DateTime.now().millisecondsSinceEpoch;

      // Запрашиваем биометрию на устройстве
      final biometricSuccess = await BiometricAuth.authenticate();

      // Запоминаем время завершения
      final biometricEndTime = DateTime.now().millisecondsSinceEpoch;

      if (!biometricSuccess) {
        _errorMessage = 'Биометрия отклонена';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Отправляем timestamp на сервер
      final result = await _apiService.biometricLogin(_deviceId!, biometricEndTime);

      if (result != null && result['user'] != null) {
        _user = User.fromJson(result['user']);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Ошибка биометрической авторизации';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Ошибка: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Регистрация устройства для биометрии
  Future<bool> registerBiometricDevice() async {
    if (_deviceId == null || _user == null) return false;

    try {
      final success = await _apiService.registerBiometric(_deviceId!);
      if (success) {
        _isBiometricRegistered = true;
        await Storage.setString('biometric_registered', 'true');
        notifyListeners();
      }
      return success;
    } catch (e) {
      if (kDebugMode) {
        print('Biometric register error: $e');
      }
      return false;
    }
  }

  ApiService get apiService => _apiService;
  
  String? get currentUserId => _user?.id;
  List<String> get userRoles => _user?.roles ?? [];
  bool hasRole(String role) => _user?.roles.contains(role) ?? false;
}
