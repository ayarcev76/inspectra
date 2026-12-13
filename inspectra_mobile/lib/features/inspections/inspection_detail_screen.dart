import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di/app_services.dart';
import '../../data/models/inspection.dart';
import '../../data/repositories/inspections_repository.dart';

/// Детали инспекции: чек-листы и действия start/complete.
class InspectionDetailScreen extends StatefulWidget {
  const InspectionDetailScreen({super.key, required this.inspectionId});

  final String inspectionId;

  @override
  State<InspectionDetailScreen> createState() => _InspectionDetailScreenState();
}

class _InspectionDetailScreenState extends State<InspectionDetailScreen> {
  late final InspectionsRepository _repo;
  Inspection? _inspection;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = AppServices.instance.inspectionsRepository;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final item = await _repo.getInspection(widget.inspectionId, forceRefresh: true);
      if (!mounted) return;
      setState(() {
        _inspection = item;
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

  Future<void> _changeStatus({required bool start}) async {
    setState(() => _busy = true);
    try {
      final updated = start
          ? await _repo.startInspection(widget.inspectionId)
          : await _repo.completeInspection(widget.inspectionId);
      if (!mounted) return;
      setState(() {
        _inspection = updated;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(start ? 'Инспекция начата' : 'Инспекция завершена')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _inspection;
    return Scaffold(
      appBar: AppBar(
        title: Text(item?.inspectionNo ?? 'Инспекция'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _busy ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : item == null
                  ? const Center(child: Text('Нет данных'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _infoCard(context, item),
                          const SizedBox(height: 16),
                          if (_busy) const LinearProgressIndicator(),
                          if (item.status == 'draft')
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _changeStatus(start: true),
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Начать инспекцию'),
                            ),
                          if (item.status == 'in_progress')
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _changeStatus(start: false),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppThemeColor.success,
                              ),
                              icon: const Icon(Icons.check),
                              label: const Text('Завершить инспекцию'),
                            ),
                          const SizedBox(height: 24),
                          Text(
                            'Чек-листы',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          ...item.checklists.map(
                            (cl) => Card(
                              child: ListTile(
                                leading: const Icon(Icons.checklist_rtl),
                                title: Text(
                                  cl.checklistName ??
                                      AppConstants.checklistTypeLabel(
                                          cl.checklistTypeCode),
                                ),
                                subtitle: Text(
                                    'Отвечено: ${cl.answers.length}'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => context.push(
                                  '/checklists/${item.id}/${cl.id}',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }

  Widget _infoCard(BuildContext context, Inspection item) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _chip(context, AppConstants.statusLabel(item.status)),
                const Spacer(),
                if (item.score != null)
                  Text('Оценка: ${item.score}%',
                      style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            if (item.workplace != null && item.workplace!.isNotEmpty)
              _row(Icons.place_outlined, 'Место работ', item.workplace!),
            _row(Icons.category_outlined, 'Типы чек-листов',
                item.checklistTypes.map(AppConstants.checklistTypeLabel).join(', ')),
            if (item.violationsCount != null)
              _row(Icons.warning_amber_outlined, 'Нарушений',
                  '${item.violationsCount}'),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          SizedBox(
            width: 130,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

/// Локальные цветовые константы (без импорта темы во избежание циклов).
class AppThemeColor {
  static const Color success = Color(0xFF2E7D32);
}
