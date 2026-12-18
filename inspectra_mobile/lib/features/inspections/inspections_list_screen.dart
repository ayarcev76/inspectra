import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/di/app_services.dart';
import '../../core/router/app_router.dart';
import '../../core/router/route_observer.dart';
import '../../data/models/inspection.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/inspection_requisites.dart';
import '../../widgets/app_header.dart';
import '../../widgets/offline_banner.dart';
import '../../widgets/status_chip.dart';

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
    _load();
    _triggerSync();
  }

  void _triggerSync() {
    unawaited(
      AppServices.instance.syncService.requestSync().then<void>(
            (_) {},
            onError: (_) {},
          ),
    );
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final items = await _repo.getInspections();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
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
    _triggerSync();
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
                (i.workplace ?? '').toLowerCase().contains(q) ||
                (i.enterpriseName ?? '').toLowerCase().contains(q) ||
                (i.departmentName ?? '').toLowerCase().contains(q) ||
                (i.contractorOrganizationName ?? '').toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      bottomNavigationBar: const AppBottomNav(current: kInspectionsPath),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: const AppHeader(
                icon: Icons.fact_check_outlined,
                title: 'Инспекции',
                subtitle: 'Управление инспекциями производственной безопасности.',
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Поиск по номеру или месту работ',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _filter = v),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _syncAndReload,
                child: _buildBody(filtered),
              ),
            ),
          ],
        ),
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
        children: [
          _buildNewButton(),
          const SizedBox(height: 60),
          const Center(child: Text('Инспекций пока нет')),
        ],
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(12, 12, 12, 24 + bottomInset),
      itemCount: items.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == 0) return _buildNewButton();
        final item = items[index - 1];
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

  Widget _buildNewButton() {
    return FilledButton.icon(
      onPressed: () async {
        final created = await context.push<bool>('/inspections/new');
        if (created == true) _load();
      },
      icon: const Icon(Icons.add),
      label: const Text('Новая инспекция'),
    );
  }
}

class _InspectionCard extends StatelessWidget {
  const _InspectionCard({required this.inspection, required this.onTap});

  final Inspection inspection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateStr = inspection.createdAt != null
        ? DateFormat('dd.MM.yyyy HH:mm').format(inspection.createdAt!)
        : '';

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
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
                  StatusChip(status: inspection.status),
                ],
              ),
              const SizedBox(height: 6),
              InspectionRequisites(
                inspection: inspection,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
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
