import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/remote/inbox_api.dart';
import 'push_service.dart';

/// Счётчик непрочитанных уведомлений и синхронизация между экранами.
class NotificationsController extends ChangeNotifier {
  NotificationsController({
    required InboxApi api,
    PushService? pushService,
  }) : _api = api,
       _push = pushService {
    _push?.foregroundMessageTick.addListener(_onForegroundMessage);
  }

  final InboxApi _api;
  final PushService? _push;

  int _unreadCount = 0;
  bool _refreshing = false;

  int get unreadCount => _unreadCount;

  /// Запросить актуальный счётчик непрочитанных с сервера.
  Future<void> refreshUnreadCount() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final count = await _api.unreadCount();
      setUnreadCount(count);
    } catch (_) {
      // Офлайн или сервер недоступен — оставляем прежнее значение.
    } finally {
      _refreshing = false;
    }
  }

  /// Установить счётчик (например, из ответа списка уведомлений).
  void setUnreadCount(int value) {
    final normalized = value < 0 ? 0 : value;
    if (_unreadCount == normalized) return;
    _unreadCount = normalized;
    notifyListeners();
  }

  void reset() => setUnreadCount(0);

  void _onForegroundMessage() {
    unawaited(refreshUnreadCount());
  }

  @override
  void dispose() {
    _push?.foregroundMessageTick.removeListener(_onForegroundMessage);
    super.dispose();
  }
}
