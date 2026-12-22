import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di/app_services.dart';
import '../../core/router/route_observer.dart';
import '../../core/scoring.dart';
import '../../data/local/app_database.dart';
import '../../data/models/inspection.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../widgets/app_header.dart';

/// Детали инспекции: чек-листы и действия start/complete.
class InspectionDetailScreen extends StatefulWidget {
  const InspectionDetailScreen({super.key, required this.inspectionId});

  final String inspectionId;

  @override
  State<InspectionDetailScreen> createState() => _InspectionDetailScreenState();
}

class _InspectionDetailScreenState extends State<InspectionDetailScreen>
    with RefreshOnShowMixin<InspectionDetailScreen> {
  late final InspectionsRepository _repo;
  late final AppDatabase _db;
  Inspection? _inspection;
  String _enterpriseName = 'Не указано';
  String _departmentName = 'Не указано';
  Map<String, List<LocalAnswer>> _localAnswers = {};
  Map<String, Map<String, String>> _itemSectionByChecklist = {};
  Map<String, String> _checklistTypeNames = {};
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _localValidationError;
  String? _completionError;

  @override
  void initState() {
    super.initState();
    _repo = AppServices.instance.inspectionsRepository;
    _db = AppServices.instance.database;
    AppServices.instance.syncService.addListener(_onSyncChanged);
    _load();
  }

  @override
  void onScreenShown() {
    _load(showLoading: false);
    _syncAndReload();
  }

  Future<void> _syncAndReload() async {
    // Синхронизация не должна задерживать показ локальных данных.
    unawaited(
      AppServices.instance.syncService.requestSync().then<void>(
            (_) {},
            onError: (_) {},
          ),
    );
    if (mounted) await _load(showLoading: false);
  }

  @override
  void dispose() {
    AppServices.instance.syncService.removeListener(_onSyncChanged);
    super.dispose();
  }

  Future<(String, String)> _resolvePlaceNames(Inspection item) async {
    var enterpriseName = (item.enterpriseName ?? '').trim();
    if (enterpriseName.isEmpty) enterpriseName = '—';
    var departmentName = (item.departmentName ?? '').trim();
    if (departmentName.isEmpty) departmentName = '—';
    if (enterpriseName == '—') {
      try {
        final enterprises = await _db.allEnterprises();
        for (final e in enterprises) {
          if (e.id == item.enterpriseId) {
            enterpriseName = e.name;
            break;
          }
        }
      } catch (_) {
        // Справочник может быть ещё не загружен.
      }
    }
    if (departmentName == '—' && item.departmentId != null) {
      try {
        final departments = await _db.departmentsOf(item.enterpriseId);
        for (final d in departments) {
          if (d.id == item.departmentId) {
            departmentName = d.name;
            break;
          }
        }
      } catch (_) {
        // Справочник может быть ещё не загружен.
      }
    }
    return (enterpriseName, departmentName);
  }

  Future<void> _onSyncChanged() async {
    if (!mounted || _busy) return;
    try {
      final item = await _repo.getInspection(widget.inspectionId);
      await _refreshLocalAnswers(item);
      final names = await _resolvePlaceNames(item);
      final checklistTypes = await _db.allChecklistTypes();
      final completionError =
          await _db.inspectionActionError(widget.inspectionId, 'complete');
      if (!mounted) return;
      setState(() {
        _inspection = item;
        _enterpriseName = names.$1;
        _departmentName = names.$2;
        _checklistTypeNames = {
          for (final t in checklistTypes) t.code: t.name,
        };
        _completionError = completionError;
      });
    } catch (_) {
      // Локальной записи ещё нет — ничего не меняем.
    }
  }

  Future<void> _refreshLocalAnswers(Inspection inspection) async {
    final map = <String, List<LocalAnswer>>{};
    final sectionMaps = <String, Map<String, String>>{};
    for (final cl in inspection.checklists) {
      map[cl.id] = await _db.answersOfChecklist(cl.id);
      final questions = await _repo.getCachedQuestions(cl.id);
      if (questions != null) {
        final itemSection = <String, String>{};
        for (final section in questions.sections) {
          for (final q in section.questions) {
            itemSection[q.itemId] = section.sectionId;
          }
        }
        sectionMaps[cl.id] = itemSection;
      }
    }
    _localAnswers = map;
    _itemSectionByChecklist = sectionMaps;
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final item = await _repo.getInspection(widget.inspectionId);
      await _refreshLocalAnswers(item);
      final names = await _resolvePlaceNames(item);
      final checklistTypes = await _db.allChecklistTypes();
      final completionError =
          await _db.inspectionActionError(widget.inspectionId, 'complete');
      if (!mounted) return;
      setState(() {
        _inspection = item;
        _enterpriseName = names.$1;
        _departmentName = names.$2;
        _checklistTypeNames = {
          for (final t in checklistTypes) t.code: t.name,
        };
        _completionError = completionError;
        _localValidationError = null;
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

  Future<void> _changeStatus({required bool start}) async {
    if (!start) {
      final validation = await _repo.validateCompletion(widget.inspectionId);
      if (!mounted) return;
      if (!validation.isComplete) {
        setState(() {
          _localValidationError = validation.message;
          _completionError = null;
        });
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _localValidationError = null;
      if (!start) _completionError = null;
    });
    final sync = AppServices.instance.syncService;
    try {
      final now = DateTime.now();
      // Сначала фиксируем действие локально: даже без сети инспекция
      // меняет статус и действие попадёт в отложенную синхронизацию.
      await _db.updateInspectionStatusLocal(
        widget.inspectionId,
        start ? 'in_progress' : 'completed',
        startedAt: start ? now : null,
        completedAt: start ? null : now,
        syncState: 'local',
      );
      await sync.enqueueInspectionAction(
        widget.inspectionId,
        start ? 'start' : 'complete',
      );

      // Синхронизацию запускаем в фоне: локальный статус уже сохранён,
      // действие в очереди, UI не ждёт сетевых таймаутов.
      unawaited(
        sync.requestSync().then<void>((_) {}, onError: (_) {}),
      );

      Inspection? updated;
      try {
        updated = await _repo.getInspection(widget.inspectionId);
      } catch (_) {
        updated = _inspection;
      }
      if (updated != null) {
        await _refreshLocalAnswers(updated);
      }
      final completionError =
          await _db.inspectionActionError(widget.inspectionId, 'complete');
      if (!mounted) return;
      setState(() {
        _inspection = updated ?? _inspection;
        _completionError = completionError;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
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
                      onRefresh: () async {
                        unawaited(
                          AppServices.instance.syncService
                              .requestSync()
                              .then<void>((_) {}, onError: (_) {}),
                        );
                        if (mounted) await _load();
                      },
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          16,
                          16,
                          16 + MediaQuery.viewPaddingOf(context).bottom,
                        ),
                        children: [
                          AppHeader(
                            icon: Icons.fact_check_outlined,
                            title: item.inspectionNo ?? 'Инспекция',
                            subtitleLines: [
                              _enterpriseName,
                              _departmentName,
                              item.workplace != null && item.workplace!.isNotEmpty
                                  ? item.workplace!
                                  : '—',
                              if (item.contractorOrganizationId != null)
                                item.contractorOrganizationName != null &&
                                        item.contractorOrganizationName!.isNotEmpty
                                    ? item.contractorOrganizationName!
                                    : '—',
                            ],
                          ),
                          const SizedBox(height: 16),
                          _infoCard(context, item),
                          if (_localValidationError != null) ...[
                            const SizedBox(height: 12),
                            _inlineErrorCard(
                              icon: Icons.error_outline,
                              title: 'Нельзя завершить инспекцию',
                              message: _localValidationError!,
                            ),
                          ],
                          if (_completionError != null) ...[
                            const SizedBox(height: 12),
                            _inlineErrorCard(
                              icon: Icons.cloud_off_outlined,
                              title: 'Сервер не принял завершение инспекции',
                              message: _completionError!,
                            ),
                          ],
                          if (item.workPermits.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _workPermitsCard(context, item),
                          ],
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
                          if (item.status != 'draft') ...[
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
                                        _checklistTypeName(
                                          cl.checklistTypeCode,
                                          item,
                                        ),
                                  ),
                                  subtitle: Text(
                                      'Отвечено: ${_answeredCount(cl)}'),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => context.push(
                                    '/checklists/${item.id}/${cl.id}',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
    );
  }

  String _checklistTypeName(String code, Inspection item) {
    final cached = _checklistTypeNames[code]?.trim();
    if (cached != null && cached.isNotEmpty) return cached;
    for (final cl in item.checklists) {
      if (cl.checklistTypeCode == code) {
        final name = cl.checklistName?.trim();
        if (name != null && name.isNotEmpty) return name;
      }
    }
    return AppConstants.checklistTypeLabel(code);
  }

  /// Количество отвеченных пунктов чек-листа с учётом локальных,
  /// ещё не отправленных на сервер ответов (офлайн-первый режим).
  int _answeredCount(InspectionChecklist cl) {
    final local = _localAnswers[cl.id];
    final localCount = local?.length ?? 0;
    return localCount > cl.answers.length ? localCount : cl.answers.length;
  }

  /// Итоги ответов чек-листа: локальная БД приоритетнее серверного снимка.
  ({int passed, int failed, int violations, int answered}) _answerStats(
    InspectionChecklist cl,
  ) {
    final answers = <String, ({String? status, String? naSubtype})>{};
    final local = _localAnswers[cl.id];
    if (local != null && local.isNotEmpty) {
      for (final a in local) {
        answers[a.checklistItemId] = (
          status: a.status,
          naSubtype: a.naSubtype,
        );
      }
    } else {
      for (final a in cl.answers) {
        answers[a.checklistItemId] = (
          status: a.status,
          naSubtype: a.naSubtype,
        );
      }
    }
    final outcome = calculateChecklistOutcome(
      answers: answers,
      itemSection: _itemSectionByChecklist[cl.id] ?? const {},
    );
    return (
      passed: outcome.passed,
      failed: outcome.failed,
      violations: outcome.violations,
      answered: answers.length,
    );
  }

  ({int passed, int failed, int violations, int answered}) _inspectionStats(
    Inspection item,
  ) {
    var passed = 0;
    var failed = 0;
    var violations = 0;
    var answered = 0;
    for (final cl in item.checklists) {
      final s = _answerStats(cl);
      passed += s.passed;
      failed += s.failed;
      violations += s.violations;
      answered += s.answered;
    }
    return (
      passed: passed,
      failed: failed,
      violations: violations,
      answered: answered,
    );
  }

  Widget _infoCard(BuildContext context, Inspection item) {
    final theme = Theme.of(context);
    final stats = _inspectionStats(item);
    final hasLocalOrServerAnswers = stats.answered > 0;
    final score = hasLocalOrServerAnswers
        ? calculateScore(stats.passed, stats.failed)
        : item.score;
    final violations =
        hasLocalOrServerAnswers ? stats.violations : item.violationsCount;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _chip(context, AppConstants.statusLabel(item.status)),
                if (item.isLocalOnly) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Ожидает синхронизации',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: theme.colorScheme.tertiary),
                    ),
                  ),
                ],
                const Spacer(),
                if (score != null)
                  Text('Оценка: $score%',
                      style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            if (item.workplace != null && item.workplace!.isNotEmpty)
              _row(Icons.place_outlined, 'Место работ', item.workplace!),
            _row(
              Icons.category_outlined,
              'Типы чек-листов',
              item.checklistTypes
                  .map((code) => _checklistTypeName(code, item))
                  .join(', '),
            ),
            if (violations != null)
              _row(Icons.warning_amber_outlined, 'Нарушений',
                  '$violations'),
          ],
        ),
      ),
    );
  }

  String _formatPermitDate(String? value) {
    if (value == null || value.isEmpty) return '—';
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  Widget _workPermitsCard(BuildContext context, Inspection item) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Наряды-допуски',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...item.workPermits.map((permit) {
              final absent = permit.isAbsent;
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: absent ? const Color(0xFFFFF8E7) : const Color(0xFFF5F8FC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: absent ? const Color(0xFFF0D9A0) : const Color(0xFFDCE6F2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppConstants.workPermitTypeLabel(
                              permit.checklistTypeCode,
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (absent)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE0B2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Наряд-допуск отсутствует',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF7A4E00),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Номер наряда-допуска: ${permit.permitNumber ?? '—'}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Дата выдачи: ${_formatPermitDate(permit.permitIssuedAt)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _inlineErrorCard({
    required IconData icon,
    required String title,
    required String message,
  }) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.onErrorContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ),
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
