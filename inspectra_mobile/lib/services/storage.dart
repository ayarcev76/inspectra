import 'dart:convert';
import 'dart:io';

class Storage {
  static const String _filePath = 'inspectra_prefs.json';
  
  static Future<Map<String, String>> _read() async {
    try {
      final file = File(_filePath);
      if (await file.exists()) {
        final content = await file.readAsString();
        return Map<String, String>.from(jsonDecode(content));
      }
    } catch (e) {
      print('Storage read error: $e');
    }
    return {};
  }
  
  static Future<void> _write(Map<String, String> data) async {
    try {
      final file = File(_filePath);
      await file.writeAsString(jsonEncode(data));
    } catch (e) {
      print('Storage write error: $e');
    }
  }
  
  static Future<String?> getString(String key) async {
    final data = await _read();
    return data[key];
  }
  
  static Future<void> setString(String key, String value) async {
    final data = await _read();
    data[key] = value;
    await _write(data);
  }
  
  static Future<void> remove(String key) async {
    final data = await _read();
    data.remove(key);
    await _write(data);
  }
}
