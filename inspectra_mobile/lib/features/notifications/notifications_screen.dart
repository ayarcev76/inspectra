import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/di/app_services.dart';
import '../../core/notifications/notifications_controller.dart';
import '../../core/router/route_observer.dart';
import '../../data/models/user_notification.dart';
import '../../data/remote/inbox_api.dart';
import '../../widgets/app_header.dart';

/// Экран входящих уведомлений пользователя (серверный inbox).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with RefreshOnShowMixin<NotificationsScreen> {
  late final InboxApi _api;
  late final NotificationsController _controller;

  List<UserNotification> _items = [];
  List<InboxEventType> _eventTypes = [];
  String? _selectedEvent;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = AppServices.instance.inboxApi;
    _controller = AppServices.instance.notificationsController;
    _controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void onScreenShown() {
    _load(showLoading: _items.isEmpty);
  }

  Future<void> _load({bool showLoading = false}) async {
    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final page = await _api.list(eventKey: _selectedEvent);
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _eventTypes = page.eventTypes;
        _loading = false;
        _error = null;
      });
      _controller.setUnreadCount(page.unreadCount);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _selectEvent(String? eventKey) async {
    if (_selectedEvent == eventKey) return;
    setState(() {
      _selectedEvent = eventKey;
      _loading = true;
      _error = null;
    });
    await _load();
  }

  Future<void> _open(UserNotification item) async {
    if (!item.isRead) {
      final index = _items.indexWhere((e) => e.id == item.id);
      if (index >= 0) {
        setState(() {
          _items[index] = item.copyWith(isRead: true, readAt: DateTime.now());
        });
      }
      try {
        await _api.markRead(item.id);
        _controller.setUnreadCount(_controller.unreadCount - 1);
      } catch (_) {
        await _load();
      }
    }
    final inspectionId = item.inspectionId;
    if (inspectionId != null && mounted) {
      await context.push('/inspections/$inspectionId');
      if (mounted) unawaited(_load());
    }
  }

  Future<void> _markAllRead() async {
    try {
      await _api.markAllRead();
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        _items = _items
            .map((e) => e.isRead ? e : e.copyWith(isRead: true, readAt: now))
            .toList();
      });
      _controller.setUnreadCount(0);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось отметить уведомления: $e')),
      );
    }
  }

  Future<void> _delete(UserNotification item) async {
    if (!_items.any((e) => e.id == item.id)) return;
    setState(() => _items.removeWhere((e) => e.id == item.id));
    try {
      await _api.delete(item.id);
      if (!item.isRead) {
        _controller.setUnreadCount(_controller.unreadCount - 1);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Уведомление удалено')),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось удалить уведомление: $e')),
      );
      unawaited(_load());
    }
  }

  String _formatTime(DateTime? value) {
    if (value == null) return '';
    final local = value.toLocal();
    final now = DateTime.now();
    final hm = DateFormat('HH:mm').format(local);
    final sameDay = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    if (sameDay) return 'сегодня, $hm';
    final yesterday = now.subtract(const Duration(days: 1));
    if (local.year == yesterday.year &&
        local.month == yesterday.month &&
        local.day == yesterday.day) {
      return 'вчера, $hm';
    }
    return '${DateFormat('dd.MM.yyyy').format(local)}, $hm';
  }

  (IconData, Color) _eventStyle(String eventKey) {
    switch (eventKey) {
      case 'inspection_started':
        return (Icons.play_circle_outline, const Color(0xFFF9A825));
      case 'inspection_completed':
        return (Icons.check_circle_outline, const Color(0xFF43A047));
      case 'inspection_critical_violation':
        return (Icons.warning_amber_rounded, const Color(0xFFE53935));
      case 'registration_request_created':
        return (Icons.person_add_alt_1, const Color(0xFF1976D2));
      default:
        return (Icons.notifications_outlined, const Color(0xFF1976D2));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _controller.unreadCount > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Уведомления'),
        actions: [
          if (hasUnread)
            IconButton(
              tooltip: 'Отметить все прочитанными',
              icon: const Icon(Icons.done_all),
              onPressed: _markAllRead,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: AppHeader(
                icon: Icons.notifications_outlined,
                title: 'Уведомления',
                subtitle: 'События, требующие внимания',
              ),
            ),
            if (_eventTypes.isNotEmpty) _buildFilters(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Все'),
              selected: _selectedEvent == null,
              onSelected: (_) => _selectEvent(null),
            ),
          ),
          for (final type in _eventTypes)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${type.label} (${type.count})'),
                selected: _selectedEvent == type.key,
                onSelected: (_) => _selectEvent(type.key),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return _ErrorState(
        message: _error!,
        onRetry: () => _load(showLoading: true),
      );
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            _EmptyState(),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final item = _items[i];
          final (icon, color) = _eventStyle(item.eventKey);
          return Dismissible(
            key: ValueKey(item.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: const Color(0xFFE53935),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.delete_outline, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'Удалить',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            onDismissed: (_) => _delete(item),
            child: _NotificationCard(
              item: item,
              icon: icon,
              color: color,
              time: _formatTime(item.createdAt),
              onTap: () => _open(item),
              onDelete: () => _delete(item),
            ),
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.icon,
    required this.color,
    required this.time,
    required this.onTap,
    required this.onDelete,
  });

  final UserNotification item;
  final IconData icon;
  final Color color;
  final String time;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final unread = !item.isRead;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: unread ? const Color(0xFFF0F7FF) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: unread ? const Color(0xFFBBD7F5) : const Color(0xFFE2E8F0),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (unread) ...[
                          Container(
                            margin: const EdgeInsets.only(top: 6),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight:
                                  unread ? FontWeight.w700 : FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Удалить',
                icon: Icon(
                  Icons.delete_outline,
                  color: Colors.grey.shade500,
                  size: 20,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text(
              'Не удалось загрузить уведомления',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.notifications_none,
              size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'Уведомлений нет',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            'Здесь появятся важные события',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
