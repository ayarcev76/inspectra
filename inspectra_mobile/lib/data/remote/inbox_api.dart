import '../../core/network/api_client.dart';
import '../models/user_notification.dart';

/// Эндпоинты входящих уведомлений пользователя (`/notifications/inbox`).
class InboxApi {
  InboxApi(this._client);

  final ApiClient _client;

  Future<InboxPage> list({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
    String? eventKey,
  }) async {
    final response = await _client.send(() => _client.dio.get(
          '/notifications/inbox',
          queryParameters: {
            'limit': limit,
            'offset': offset,
            if (unreadOnly) 'unread_only': true,
            if (eventKey != null && eventKey.isNotEmpty) 'event_key': eventKey,
          },
        ));
    return InboxPage.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  Future<int> unreadCount() async {
    final response = await _client.send(
      () => _client.dio.get('/notifications/inbox/unread-count'),
    );
    final data = response.data;
    if (data is Map) {
      return (data['unread_count'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }

  Future<void> markRead(String id) async {
    await _client.send(
      () => _client.dio.post('/notifications/inbox/$id/read'),
    );
  }

  Future<void> markAllRead() async {
    await _client.send(
      () => _client.dio.post('/notifications/inbox/read-all'),
    );
  }

  Future<void> delete(String id) async {
    await _client.send(
      () => _client.dio.delete('/notifications/inbox/$id'),
    );
  }
}
