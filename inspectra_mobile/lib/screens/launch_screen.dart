import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../providers/auth_provider.dart';
import '../screens/login_screen.dart';
import '../screens/welcome_screen.dart';

class LaunchScreen extends StatefulWidget {
  const LaunchScreen({super.key});

  @override
  State<LaunchScreen> createState() => _LaunchScreenState();
}

class _LaunchScreenState extends State<LaunchScreen> {
  bool _checked = false;
  bool _isValid = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final authProvider = context.read<AuthProvider>();
    
    if (authProvider.isAuthenticated) {
      try {
        // Проверяем валидность токена через API
        final isValid = await authProvider.validateToken();
        setState(() {
          _isValid = isValid;
          _checked = true;
          if (!isValid) {
            _error = 'Токен истёк — войдите снова';
          }
        });
      } catch (e) {
        setState(() {
          _isValid = false;
          _checked = true;
          _error = 'Ошибка проверки токена';
        });
      }
    } else {
      setState(() {
        _checked = true;
        _isValid = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Пока проверяем — показываем загрузку
    if (!_checked) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Загрузка...',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    // Если токен валиден — идём на welcome screen
    if (_isValid) {
      return const WelcomeScreen();
    }

    // Если токен невалиден или отсутствует — показываем логин
    return LoginScreen(errorText: _error);
  }
}
