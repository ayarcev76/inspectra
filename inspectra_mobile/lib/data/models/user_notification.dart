/// Входящее уведомление пользователя (inbox).
class UserNotification {
  const UserNotification({
    required this.id,
    required this.eventKey,
    required this.title,
    required this.body,
    required this.data,
    required this.isRead,
    this.readAt,
    this.createdAt,
  });

  final String id;
  final String eventKey;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  /// Идентификатор инспекции из payload уведомления (если есть).
  String? get inspectionId {
    final value = data['inspection_id'];
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  UserNotification copyWith({bool? isRead, DateTime? readAt}) =>
      UserNotification(
        id: id,
        eventKey: eventKey,
        title: title,
        body: body,
        data: data,
        isRead: isRead ?? this.isRead,
        readAt: readAt ?? this.readAt,
        createdAt: createdAt,
      );

  factory UserNotification.fromJson(Map<String, dynamic> json) =>
      UserNotification(
        id: json['id'].toString(),
        eventKey: (json['event_key'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        body: (json['body'] ?? '').toString(),
        data: json['data'] is Map
            ? Map<String, dynamic>.from(json['data'] as Map)
            : const {},
        isRead: json['is_read'] as bool? ?? false,
        readAt: json['read_at'] != null
            ? DateTime.tryParse(json['read_at'].toString())
            : null,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString())
            : null,
      );
}

/// Тип события для фильтра уведомлений.
class InboxEventType {
  const InboxEventType({
    required this.key,
    required this.label,
    required this.count,
  });

  final String key;
  final String label;
  final int count;

  factory InboxEventType.fromJson(Map<String, dynamic> json) => InboxEventType(
        key: (json['key'] ?? '').toString(),
        label: (json['label'] ?? json['key'] ?? '').toString(),
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}

/// Ответ API списка входящих уведомлений.
class InboxPage {
  const InboxPage({
    required this.items,
    required this.unreadCount,
    required this.total,
    required this.eventTypes,
  });

  final List<UserNotification> items;
  final int unreadCount;
  final int total;
  final List<InboxEventType> eventTypes;

  factory InboxPage.fromJson(Map<String, dynamic> json) => InboxPage(
        items: (json['items'] as List?)
                ?.map((e) =>
                    UserNotification.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
        unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
        eventTypes: (json['event_types'] as List?)
                ?.map((e) =>
                    InboxEventType.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}
