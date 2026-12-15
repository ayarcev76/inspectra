import 'package:flutter/foundation.dart';

import '../../data/models/user.dart';
import '../../data/repositories/auth_repository.dart';

/// Состояние аутентификации для UI.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    _repository.onSessionExpired = _onSessionExpired;
  }

  final AuthRepository _repository;

  User? _user;
  bool _initializing = true;
  bool _busy = false;
  String? _error;

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get initializing => _initializing;
  bool get busy => _busy;
  String? get error => _error;
  bool get hasBiometricLogin => _repository.hasBiometricLogin;

  /// Восстановить сессию при запуске приложения.
  Future<void> bootstrap() async {
    _initializing = true;
    notifyListeners();
    _user = await _repository.restore();
    _initializing = false;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _repository.login(email.trim(), password);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> loginWithBiometrics() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.biometricLogin();
      if (result == null) {
        _busy = false;
        notifyListeners();
        return false;
      }
      _user = result.user;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> isBiometricSupported() => _repository.isBiometricSupported();

  Future<bool> enableBiometric() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.enableBiometric();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> disableBiometric() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.disableBiometric();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    _user = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
  }

  void _onSessionExpired() {
    _user = null;
    notifyListeners();
  }
}
