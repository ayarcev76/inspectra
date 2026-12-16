import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/app_services.dart';
import '../../core/router/route_observer.dart';
import '../../data/models/inspection.dart';
import '../../widgets/app_header.dart';

/// Экран уведомлений. На данный момент формируется из локальных данных:
/// предупреждения о незавершённых инспекциях, которые нужно закрыть до 21:00.
/// В будущем сюда будет подключён источник серверных уведомлений.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with RefreshOnShowMixin<NotificationsScreen> {
  List<Inspection> _pending = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void onScreenShown() {
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await AppServices.instance.inspectionsRepository
          .getInspections();
      if (!mounted) return;
      setState(() {
        _pending =
            items.where((i) => i.status == 'draft' || i.status == 'in_progress').toList();
      });
    } catch (_) {
      // Офлайн/нет данных — показываем пустое состояние.
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <_NotificationItem>[
      // Уведомление о незавершённых инспекциях (дедлайн до 21:00).
      if (_pending.isNotEmpty)
        _NotificationItem(
          icon: Icons.hourglass_top,
          color: const Color(0xFFF9A825),
          title: 'Незавершённые инспекции',
          body:
              'У вас ${_pending.length} ${_ending(_pending.length)}. Завершите их до 21:00 текущего дня.',
          time: 'сегодня',
          onTap: () => context.go('/inspections'),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Уведомления')),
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
            Expanded(
              child: items.isEmpty
                  ? const _EmptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _NotificationCard(items[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _ending(int n) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod100 >= 11 && mod100 <= 14) return 'незавершённых инспекций';
    if (mod10 == 1) return 'незавершённая инспекция';
    if (mod10 >= 2 && mod10 <= 4) return 'незавершённые инспекции';
    return 'незавершённых инспекций';
  }
}

class _NotificationItem {
  const _NotificationItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.time,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String time;
  final VoidCallback? onTap;
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard(this.item);

  final _NotificationItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(item.icon, color: item.color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      style: TextStyle(
                          fontSize: 13, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.time,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            ],
          ),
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