import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/di/app_services.dart';
import '../../core/router/app_router.dart';
import '../../core/router/route_observer.dart';
import '../../data/models/inspection.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/brand_shield.dart';
import '../../widgets/inspection_requisites.dart';
import '../../widgets/server_status_indicator.dart';
import '../../widgets/status_chip.dart';
import '../auth/auth_provider.dart';

/// Домашняя страница — личная статистика инспектора.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with RefreshOnShowMixin<HomeScreen> {
  late final InspectionsRepository _repo;
  List<Inspection> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _repo = AppServices.instance.inspectionsRepository;
    AppServices.instance.syncService.addListener(_onSyncChanged);
    _load();
  }

  @override
  void dispose() {
    AppServices.instance.syncService.removeListener(_onSyncChanged);
    super.dispose();
  }

  void _onSyncChanged() {
    if (!mounted) return;
    _load(showLoading: false);
  }

  @override
  void onScreenShown() {
    _load(showLoading: false);
    _triggerSync();
    unawaited(
      AppServices.instance.notificationsController.refreshUnreadCount(),
    );
  }

  void _triggerSync() {
    unawaited(
      AppServices.instance.syncService.requestSync().then<void>(
        (_) {},
        onError: (_) {},
      ),
    );
  }

  Future<void> _syncAndReload() async {
    _triggerSync();
    if (mounted) await _load(showLoading: false);
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) setState(() => _loading = true);
    try {
      final items = await _repo.getInspections();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final greeting = _greeting();
    final dark = Theme.of(context).brightness == Brightness.dark;

    final incomplete = _items
        .where((i) => i.status == 'draft' || i.status == 'in_progress')
        .length;
    final total = _items.length;
    var inProgress = 0;
    var completed = 0;
    for (final i in _items) {
      if (i.status == 'draft' || i.status == 'in_progress') inProgress++;
      if (i.status == 'completed') completed++;
    }

    return Scaffold(
      bottomNavigationBar: const AppBottomNav(current: kHomePath),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _syncAndReload,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  children: [
                    // Шапка: приветствие + бренд + доступ к уведомлениям
                    Row(
                      children: [
                        const BrandShield(size: 46),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                greeting,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                (user?.fullName ?? 'Пользователь').trim(),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ListenableBuilder(
                          listenable: AppServices
                              .instance.notificationsController,
                          builder: (context, _) {
                            final unread = AppServices
                                .instance.notificationsController.unreadCount;
                            return IconButton(
                              tooltip: 'Уведомления',
                              icon: Badge.count(
                                count: unread,
                                isLabelVisible: unread > 0,
                                child: const Icon(Icons.notifications_outlined),
                              ),
                              onPressed: () => context.push(kNotificationsPath),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'Профиль',
                          icon: const Icon(Icons.person_outline),
                          onPressed: () => context.push('/profile'),
                        ),
                        const ServerStatusIndicator(),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Предупреждение о незавершённых инспекциях.
                    if (incomplete > 0)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3CD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF0D9A0)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.alarm,
                              color: Color(0xFFB26A00),
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Есть незавершённые инспекции',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF7A4E00),
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Завершите все инспекции до 21:00 текущего '
                                    'дня, чтобы данные корректно синхронизировались.',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF8A5A00),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    height: 36,
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          context.go(kInspectionsPath),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 36),
                                        visualDensity: VisualDensity.compact,
                                        foregroundColor: const Color(
                                          0xFF7A4E00,
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xFFD5B66A),
                                        ),
                                      ),
                                      child: const Text('Перейти к инспекциям'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_loading && _items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ваша статистика',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: dark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStats(
                        context,
                        total: total,
                        inProgress: inProgress,
                        completed: completed,
                      ),
                      const SizedBox(height: 24),
                      _buildRecent(context),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'Доброй ночи';
    if (h < 12) return 'Доброе утро';
    if (h < 18) return 'Добрый день';
    return 'Добрый вечер';
  }

  Widget _buildStats(
    BuildContext context, {
    required int total,
    required int inProgress,
    required int completed,
  }) {
    final stats = [
      (
        label: 'Всего',
        value: total.toString(),
        icon: Icons.assessment_outlined,
        color: const Color(0xFF1976D2),
      ),
      (
        label: 'В работе',
        value: inProgress.toString(),
        icon: Icons.trending_up,
        color: const Color(0xFFF9A825),
      ),
      (
        label: 'Завершено',
        value: completed.toString(),
        icon: Icons.check_circle_outline,
        color: const Color(0xFF43A047),
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < stats.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              label: stats[i].label,
              value: stats[i].value,
              icon: stats[i].icon,
              color: stats[i].color,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRecent(BuildContext context) {
    final recent = _items.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Инспекции',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: () => context.push(kInspectionsPath),
              child: const Text('Все инспекции'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: Text(
                  'Инспекций пока нет',
                  style: TextStyle(color: Colors.grey.shade500),
                ),
              ),
            ),
          )
        else
          ...recent.map((i) => _RecentInspectionCard(inspection: i)),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () async {
            final created = await context.push<bool>('/inspections/new');
            if (created == true) _load();
          },
          icon: const Icon(Icons.add),
          label: const Text('Новая инспекция'),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: dark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: dark ? Colors.white70 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentInspectionCard extends StatelessWidget {
  const _RecentInspectionCard({required this.inspection});

  final Inspection inspection;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          Icons.fact_check_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          inspection.inspectionNo ??
              (inspection.isLocalOnly ? 'Ожидает синхронизации' : 'Инспекция'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: InspectionRequisites(
          inspection: inspection,
          style: TextStyle(
            fontSize: 12,
            height: 1.35,
            color: Colors.grey.shade600,
          ),
        ),
        trailing: StatusChip(status: inspection.status),
        onTap: () => context.push('/inspections/${inspection.id}'),
      ),
    );
  }
}
