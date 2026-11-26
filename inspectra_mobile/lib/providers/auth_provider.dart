import 'package:flutter/foundation.dart';
import 'package:inspectra_mobile/services/http_client.dart';
import 'package:inspectra_mobile/models/auth_models.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService.instance;
  
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isOffline = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _apiService.isAuthenticated;
  bool get isOffline => _isOffline;
  String? get accessToken => _apiService.accessToken;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    await _apiService.loadTokens();
    if (_apiService.isAuthenticated) {
      _isOffline = false;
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
        _errorMessage = 'Нет подключения к сети';
        _isOffline = true;
      } else {
        _errorMessage = 'Ошибка авторизации. Проверьте данные.';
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

  ApiService get apiService => _apiService;
  
  String? get currentUserId => _user?.id;
  List<String> get userRoles => _user?.roles ?? [];
  bool hasRole(String role) => _user?.roles.contains(role) ?? false;
}
