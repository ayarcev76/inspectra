import 'dart:io';
import 'package:flutter/material.dart';
import 'package:inspectra_mobile/services/storage.dart';

class AppConfig {
  static const String _baseUrlKey = 'api_base_url';
  static const String _hasLaunchedKey = 'has_launched';
  static const String defaultBaseUrl = 'http://192.168.0.112:8000/api/v1';
  
  static String get baseUrl => _baseUrl ?? defaultBaseUrl;
  static String? _baseUrl;
  static bool get hasLaunched => _hasLaunched;
  static bool _hasLaunched = false;

  static Future<void> initialize() async {
    _hasLaunched = await Storage.getString(_hasLaunchedKey) != null;
    _baseUrl = await Storage.getString(_baseUrlKey);
    if (_baseUrl == null || _baseUrl!.isEmpty) {
      _baseUrl = defaultBaseUrl;
    }
  }

  static Future<void> setBaseUrl(String url) async {
    await Storage.setString(_baseUrlKey, url);
    _baseUrl = url;
  }

  static Future<void> markLaunched() async {
    await Storage.setString(_hasLaunchedKey, 'true');
    _hasLaunched = true;
  }

  static Future<String?> getLocalIpAddress() async {
    try {
      final interfaces = await NetworkInterface.list();
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          // 192.168.x.x or 10.x.x.x - typical LAN IPs
          if (addr.type == InternetAddressType.IPv4 &&
              (addr.address.startsWith('192.168.') || 
               addr.address.startsWith('10.'))) {
            return addr.address;
          }
        }
      }
    } catch (e) {
      print('Failed to get local IP: $e');
    }
    return null;
  }

  static String getRecommendedBaseUrl() {
    // Try to get local IP, fall back to common patterns
    return 'http://192.168.0.112:8000/api/v1';
  }
}
