import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  // Дефолтный адрес бэкенда
  static const String defaultBaseUrl = 'http://192.168.0.112:8000/api/v1';
  
  // Ключ для сохранения URL в SharedPreferences
  static const String _baseUrlKey = 'api_base_url';
  
  // Текущий URL (может быть перезаписан из SharedPreferences)
  static String? _cachedUrl;
  
  static String get baseUrl {
    if (_cachedUrl != null) return _cachedUrl!;
    return defaultBaseUrl;
  }

  // Загрузка сохранённого URL при старте
  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedUrl = prefs.getString(_baseUrlKey);
      if (_cachedUrl == null || _cachedUrl!.isEmpty) {
        _cachedUrl = defaultBaseUrl;
      }
    } catch (e) {
      _cachedUrl = defaultBaseUrl;
    }
  }
}
