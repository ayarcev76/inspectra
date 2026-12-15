import '../../core/network/api_client.dart';

/// Эндпоинты мобильного офлайн-режима (`/mobile`).
class MobileApi {
  MobileApi(this._client);

  final ApiClient _client;

  /// Полный набор данных для автономной работы.
  Future<Map<String, dynamic>> bootstrap() async {
    final response =
        await _client.send(() => _client.dio.get('/mobile/bootstrap'));
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Delta-синхронизация изменений и удалений после `since`.
  Future<Map<String, dynamic>> sync({
    String? since,
    String? inspectionId,
  }) async {
    final response = await _client.send(() => _client.dio.get(
          '/mobile/sync',
          queryParameters: {
            'since': ?since,
            'inspection_id': ?inspectionId,
          },
        ));
    return Map<String, dynamic>.from(response.data as Map);
  }
}
