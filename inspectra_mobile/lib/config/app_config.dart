import 'package:inspectra_mobile/services/storage.dart';

class AppConfig {
  static const String _baseUrlKey = 'api_base_url';
  static const String defaultBaseUrl = 'http://10.0.2.2:8000/api/v1';
  
  static String get baseUrl => _baseUrl ?? defaultBaseUrl;
  static String? _baseUrl;

  static Future<void> initialize() async {
    _baseUrl = await Storage.getString(_baseUrlKey) ?? defaultBaseUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    await Storage.setString(_baseUrlKey, url);
    _baseUrl = url;
  }
}
