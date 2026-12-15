import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/di/app_services.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/router/route_observer.dart';
import '../../data/models/inspection.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../core/constants/app_constants.dart';

/// Список инспекций.
class InspectionsListScreen extends StatefulWidget {
  const InspectionsListScreen({super.key});

  @override
  State<InspectionsListScreen> createState() => _InspectionsListScreenState();
}

class _InspectionsListScreenState extends State<InspectionsListScreen>
    with RefreshOnShowMixin<InspectionsListScreen> {
  late final InspectionsRepository _repo;
  List<Inspection> _items = [];
  bool _loading = true;
  String? _error;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _repo = AppServices.instance.inspectionsRepository;
    _load();
  }

  @override
  void onScreenShown() {
    _load();
    _syncAndReload();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _repo.getInspections();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  /// Явное обновление (pull-to-refresh): синхронизация с сервером и
  /// перечитывание локальной БД.
  Future<void> _syncAndReload() async {
    try {
      await AppServices.instance.syncService.requestSync();
    } catch (_) {
      // Нет сети/ошибка — показываем локальные данные.
    }
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filter.isEmpty
        ? _items
        : _items.where((i) {
            final q = _filter.toLowerCase();
            return (i.inspectionNo ?? '').toLowerCase().contains(q) ||
                (i.workplace ?? '').toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Инспекции'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Поиск по номеру или месту работ',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _filter = v),
            ),
          ),
        ),
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: FloatingActionButton.extended(
          onPressed: () async {
            final created = await context.push<bool>('/inspections/new');
            if (created == true) _load();
          },
          icon: const Icon(Icons.add),
          label: const Text('Новая инспекция'),
        ),
      ),
      body: Column(
        children: [
          const _OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _syncAndReload,
              child: _buildBody(filtered),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<Inspection> items) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return ListView(
        padding: EdgeInsets.only(bottom: bottomInset + 24),
        children: [
          const SizedBox(height: 80),
          Icon(Icons.cloud_off_outlined,
              size: 56, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Center(child: Text(_error!)),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton(
              onPressed: _syncAndReload,
              child: const Text('Повторить'),
            ),
          ),
        ],
      );
    }
    if (items.isEmpty) {
      return ListView(
        padding: EdgeInsets.only(bottom: bottomInset + 24),
        children: const [
          SizedBox(height: 100),
          Center(child: Text('Инспекций пока нет')),
        ],
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(12, 12, 12, 96 + bottomInset),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        return _InspectionCard(
          inspection: item,
          onTap: () async {
            await context.push('/inspections/${item.id}');
            _load();
          },
        );
      },
    );
  }
}

/// Баннер «Нет соединения», виден только в офлайне.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final offline = context.watch<ConnectivityService>().offline;
    if (!offline) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: Colors.amber.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Нет соединения — данные сохраняются локально и отправятся позже',
              style: TextStyle(color: Colors.orange.shade900, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectionCard extends StatelessWidget {
  const _InspectionCard({required this.inspection, required this.onTap});

  final Inspection inspection;
  final VoidCallback onTap;

  Color _statusColor(BuildContext context, String status) {
    switch (status) {
      case 'in_progress':
        return Colors.blue;
      case 'completed':
      case 'submitted':
        return Colors.green;
      case 'archived':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _statusColor(context, inspection.status);
    final dateStr = inspection.createdAt != null
        ? DateFormat('dd.MM.yyyy HH:mm').format(inspection.createdAt!)
        : '';

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      inspection.inspectionNo ??
                          (inspection.isLocalOnly
                              ? 'Ожидает синхронизации'
                              : 'Инспекция'),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      AppConstants.statusLabel(inspection.status),
                      style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12),
                    ),
                  ),
                ],
              ),
              if (inspection.workplace != null &&
                  inspection.workplace!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.place_outlined,
                        size: 16, color: theme.colorScheme.outline),
                    const SizedBox(width: 4),
                    Expanded(child: Text(inspection.workplace!)),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  if (dateStr.isNotEmpty)
                    Text(dateStr, style: theme.textTheme.bodySmall),
                  const Spacer(),
                  if (inspection.score != null)
                    Text('Оценка: ${inspection.score}%',
                        style: theme.textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
