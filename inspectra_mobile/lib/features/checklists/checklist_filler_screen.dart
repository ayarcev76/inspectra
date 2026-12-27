import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/checklist_dependencies.dart';
import '../../core/di/app_services.dart';
import '../../core/photo_rules.dart';
import '../../core/router/route_observer.dart';
import '../../core/scoring.dart';
import '../../data/local/app_database.dart';
import '../../data/models/checklist_question.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../widgets/app_header.dart';
import '../photos/photo_section.dart';
import 'answer_tile.dart';

/// Экран заполнения чек-листа (повторяет ChecklistFiller веб-интерфейса).
///
/// Офлайн-первый: сначала показываем кэш вопросов (с признаком «из кэша»),
/// затем обновляем в фоне. Ответы сохраняются локально и ставятся в очередь
/// синхронизации; сеть используется только для фоновой отправки.
class ChecklistFillerScreen extends StatefulWidget {
  const ChecklistFillerScreen({
    super.key,
    required this.inspectionId,
    required this.checklistId,
  });

  final String inspectionId;
  final String checklistId;

  @override
  State<ChecklistFillerScreen> createState() => _ChecklistFillerScreenState();
}

class _ChecklistFillerScreenState extends State<ChecklistFillerScreen>
    with RefreshOnShowMixin<ChecklistFillerScreen> {
  late final InspectionsRepository _repo;
  late final AppDatabase _db;

  ChecklistQuestions? _data;
  bool _loading = true;
  bool _saving = false;
  bool _fromCache = false;
  DateTime? _cacheUpdatedAt;
  String? _error;
  String? _lastError;
  String? _inspectionStatus;
  List<SyncQueueData> _conflicts = const [];

  final Map<String, AnswerState> _answers = {};
  final Map<String, TextEditingController> _controllers = {};
  final Set<String> _expanded = {};
  final Set<String> _commentTouched = {};

  /// Последовательная запись локальных изменений в БД (не теряем при
  /// быстром переключении ответов).
  Future<void> _writeChain = Future.value();

  /// Редактирование разрешено только для инспекции «В работе».
  bool get _readOnly =>
      _inspectionStatus != null && _inspectionStatus != 'in_progress';

  @override
  void initState() {
    super.initState();
    _repo = AppServices.instance.inspectionsRepository;
    _db = AppServices.instance.database;
    AppServices.instance.syncService.addListener(_onSyncCompleted);
    _load();
  }

  @override
  void dispose() {
    AppServices.instance.syncService.removeListener(_onSyncCompleted);
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void onScreenShown() {
    _refreshSilently();
    // Синхронизацию запускаем в фоне, не задерживая работу с чек-листом.
    unawaited(
      AppServices.instance.syncService.requestSync().then<void>(
            (_) {},
            onError: (_) {},
          ),
    );
  }

  Future<void> _refreshSilently() async {
    try {
      final fresh = await _repo.getLocalQuestions(
        widget.inspectionId,
        widget.checklistId,
      );
      if (fresh == null || !mounted) return;
      final updatedAt =
          await _repo.getCachedQuestionsUpdatedAt(widget.checklistId);
      final cached = await _db.getInspection(widget.inspectionId);
      await _applyQuestions(
        fresh,
        fromCache: true,
        cacheUpdatedAt: updatedAt,
        status: cached?.status ?? _inspectionStatus,
        keepScreenState: true,
      );
    } catch (_) {
      // Не удалось перечитать — остаёмся на текущем состоянии экрана.
    }
  }

  /// Фоновая синхронизация завершилась — подтягиваем серверные `answer_id`,
  /// чтобы секции фото получили `answerId` и не теряли загруженные снимки.
  Future<void> _onSyncCompleted() async {
    if (!mounted) return;
    var changed = false;
    for (final itemId in _answers.keys.toList()) {
      final local = await _db.getAnswerByLocalId(_localId(itemId));
      final serverId = local?.serverAnswerId;
      if (serverId != null &&
          serverId.isNotEmpty &&
          _answers[itemId]?.serverAnswerId != serverId) {
        _answers[itemId]!.serverAnswerId = serverId;
        changed = true;
      }
    }
    final conflicts = await _db.conflictQueue();
    if (!mounted) return;
    final cached = await _db.getInspection(widget.inspectionId);
    final newStatus = cached?.status;
    if (newStatus != null && newStatus != _inspectionStatus) {
      _inspectionStatus = newStatus;
      changed = true;
    }
    if (conflicts.length != _conflicts.length) changed = true;
    _conflicts = conflicts;
    if (!mounted) return;
    final data = _data;
    if (data != null) {
      // Подтягиваем ответы, полученные/изменённые на сервере после pull.
      final fresh = await _repo.getLocalQuestions(
        widget.inspectionId,
        widget.checklistId,
      );
      if (fresh != null && mounted) {
        final updatedAt =
            await _repo.getCachedQuestionsUpdatedAt(widget.checklistId);
        await _applyQuestions(
          fresh,
          fromCache: true,
          cacheUpdatedAt: updatedAt,
          status: newStatus ?? _inspectionStatus,
          keepScreenState: true,
        );
        return;
      }
    }
    if (changed && mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      String? status;
      try {
        final inspection = await _repo.getInspection(widget.inspectionId);
        status = inspection.status;
      } catch (_) {
        final cached = await _db.getInspection(widget.inspectionId);
        status = cached?.status;
      }

      // Офлайн-первый режим: вопросы берутся из кэша или собираются из
      // локального шаблона. Сетевых запросов при открытии экрана нет.
      final local =
          await _repo.getLocalQuestions(widget.inspectionId, widget.checklistId);
      if (local != null) {
        final updatedAt =
            await _repo.getCachedQuestionsUpdatedAt(widget.checklistId);
        await _applyQuestions(
          local,
          fromCache: true,
          cacheUpdatedAt: updatedAt,
          status: status,
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _error = 'Нет сохранённых данных чек-листа. '
            'Подключитесь к сети и выполните синхронизацию.';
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

  /// Применить вопросы (с сервера или из кэша), наложив локальные ответы.
  Future<void> _applyQuestions(
    ChecklistQuestions data, {
    required bool fromCache,
    DateTime? cacheUpdatedAt,
    String? status,
    bool keepScreenState = false,
  }) async {
    // Ждём завершения локальных записей, чтобы не перетереть свежие правки.
    await _writeChain;
    final answers = <String, AnswerState>{};
    for (final section in data.sections) {
      for (final q in section.questions) {
        final local = await _db.getAnswerForItem(widget.checklistId, q.itemId);
        if (local != null && local.dirty) {
          answers[q.itemId] = AnswerState(
            status: local.status,
            naSubtype: local.naSubtype,
            comment: local.comment,
            serverAnswerId: local.serverAnswerId,
            isAuto: local.isAuto,
          );
          continue;
        }
        if (q.answer != null) {
          if (local == null || local.dirty == false) {
            await _db.applyServerAnswer(
              localId: _localId(q.itemId),
              inspectionChecklistId: widget.checklistId,
              checklistItemId: q.itemId,
              status: q.answer!.status,
              naSubtype: q.answer!.naSubtype,
              comment: q.answer!.comment,
              serverAnswerId: q.answer!.id,
              serverUpdatedAt: q.answer!.updatedAt,
              serverAnsweredAt: q.answer!.answeredAt?.toIso8601String(),
              isAuto: q.answer!.isAuto,
            );
          }
          answers[q.itemId] = AnswerState(
            status: q.answer!.status,
            naSubtype: q.answer!.naSubtype,
            comment: q.answer!.comment,
            serverAnswerId: q.answer!.id,
            isAuto: q.answer!.isAuto,
          );
        } else if (local != null) {
          answers[q.itemId] = AnswerState(
            status: local.status,
            naSubtype: local.naSubtype,
            comment: local.comment,
            serverAnswerId: local.serverAnswerId,
            isAuto: local.isAuto,
          );
        }
      }
    }

    // Синхронизируем контроллеры комментариев с новым состоянием.
    for (final entry in answers.entries) {
      final comment = entry.value.comment ?? '';
      final existing = _controllers[entry.key];
      if (entry.value.answered && existing == null) {
        _controllers[entry.key] = TextEditingController(text: comment);
      } else if (existing != null &&
          existing.text != comment &&
          !keepScreenState) {
        existing.text = comment;
      }
    }
    for (final itemId in _answers.keys) {
      if (!answers.containsKey(itemId)) {
        _controllers.remove(itemId)?.dispose();
        _commentTouched.remove(itemId);
      }
    }

    final conflicts = await _db.conflictQueue();
    if (!mounted) return;
    setState(() {
      _data = data;
      _answers
        ..clear()
        ..addAll(answers);
      _inspectionStatus = status;
      _fromCache = fromCache;
      _cacheUpdatedAt = cacheUpdatedAt;
      _loading = false;
      _error = null;
      _conflicts = conflicts;
      if (data.sections.isNotEmpty) {
        _expanded.add(data.sections.first.sectionId);
      }
    });
    _applyDependencyRules(dependencies: data.dependencies);
    _onAnswerChanged();
  }

  void _onAnswerChanged() {
    // Только локальное обновление UI и асинхронная запись в SQLite
    // (в _writeChain). Сеть здесь не используется.
    if (!mounted) return;
    setState(() {});
  }

  String _localId(String itemId) => '${widget.checklistId}:$itemId';

  void _update(String itemId, void Function(AnswerState s) mutate) {
    if (_readOnly) return;
    final state = _answers.putIfAbsent(itemId, () => AnswerState());
    // Автоответ жёстко зафиксирован, пока активен триггер.
    if (state.isAuto) return;
    final wasAnswered = state.answered;
    final previousServerId = state.serverAnswerId;
    mutate(state);
    // Создаём контроллер при первом выборе статуса — к этому моменту
    // setState уже вызван, и TextField появится в следующем кадре.
    if (!wasAnswered && state.answered && _controllers[itemId] == null) {
      _controllers[itemId] = TextEditingController(text: state.comment ?? '');
    }
    _persistState(itemId, previousServerId: previousServerId);
    _applyDependencyRules();
    _onAnswerChanged();
  }

  /// Сохранить текущее состояние ответа в локальную БД и очередь синка.
  void _persistState(String itemId, {required String? previousServerId}) {
    final state = _answers[itemId] ?? AnswerState();
    final localId = _localId(itemId);
    final answered = state.answered;
    final status = state.status;
    final naSubtype = state.naSubtype;
    final comment = state.comment;
    final serverAnswerId = state.serverAnswerId;
    final isAuto = state.isAuto;

    // Ошибка одной записи не должна ломать цепочку последующих сохранений.
    _writeChain = _writeChain.catchError((Object _) {}).then((_) async {
      if (answered && status != null) {
        // Офлайн-первый: сразу сохраняем ответ локально как «грязный».
        await _db.upsertLocalAnswer(
          localId: localId,
          inspectionChecklistId: widget.checklistId,
          checklistItemId: itemId,
          status: status,
          naSubtype: naSubtype,
          comment: comment,
          // Не затираем уже синхронизированный ID ответа.
          serverAnswerId: serverAnswerId,
          dirty: true,
          isAuto: isAuto,
        );
        await _db.enqueueAnswerUpsert(localId);
      } else {
        // Отмена ответа: удаляем локально и (если был на сервере) в очереди.
        final existing = await _db.getAnswerByLocalId(localId);
        final serverId = previousServerId ?? existing?.serverAnswerId;
        await _db.deleteLocalAnswer(localId);
        if (serverId != null && serverId.isNotEmpty) {
          await _db.enqueueAnswerDelete(
            localId: localId,
            checklistId: widget.checklistId,
            checklistItemId: itemId,
          );
        } else {
          await _db.markQueueDoneByEntity('answer', localId);
        }
      }
    });
  }

  /// Пересчитать автоответы зависимостей и применить изменения к ответам.
  void _applyDependencyRules({
    List<ChecklistDependency>? dependencies,
  }) {
    final deps = dependencies ?? _data?.dependencies ?? const <ChecklistDependency>[];
    if (deps.isEmpty) return;
    final input = <String, DependencyAnswerValue>{};
    _answers.forEach((itemId, state) {
      if (state.status != null) {
        input[itemId] = DependencyAnswerValue(
          status: state.status!,
          naSubtype: state.naSubtype,
          comment: state.comment,
          isAuto: state.isAuto,
        );
      }
    });
    final target = computeAutoAnswers(deps, input);
    final itemIds = <String>{..._answers.keys, ...target.keys};
    for (final itemId in itemIds) {
      final current = _answers[itemId];
      final desired = target[itemId];
      final currentAuto = current?.isAuto == true;
      final desiredAuto = desired?.isAuto == true;

      if (currentAuto && !desiredAuto) {
        final previousServerId = current?.serverAnswerId;
        final state = _answers[itemId];
        if (state != null) {
          state.status = null;
          state.naSubtype = null;
          state.comment = null;
          state.isAuto = false;
          state.serverAnswerId = null;
        }
        _commentTouched.remove(itemId);
        final ctrl = _controllers[itemId];
        if (ctrl != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (ctrl.text != '') ctrl.clear();
          });
        }
        _persistState(itemId, previousServerId: previousServerId);
      } else if (desiredAuto && desired != null) {
        final needsUpdate = !currentAuto ||
            current?.status != desired.status ||
            current?.naSubtype != desired.naSubtype ||
            (current?.comment ?? '') != '';
        if (needsUpdate) {
          final state = _answers.putIfAbsent(itemId, () => AnswerState());
          final previousServerId = state.serverAnswerId;
          state.status = desired.status;
          state.naSubtype = desired.naSubtype;
          state.comment = null;
          state.isAuto = true;
          _commentTouched.remove(itemId);
          _controllers[itemId]?.text = '';
          _persistState(itemId, previousServerId: previousServerId);
        }
      }
    }
  }

  /// Кнопка «Сохранить» в чек-листе сохраняет изменения только локально.
  /// Отправка на сервер выполняется по кнопкам начала/завершения инспекции.
  Future<void> _save() async {
    if (!mounted) return;
    await _writeChain;
    if (!mounted || _saving) return;
    setState(() {
      _saving = true;
      _lastError = null;
    });
    try {
      // Убеждаемся, что локальные изменения зафиксированы в SQLite.
      await _db.dirtyAnswers();
    } catch (e) {
      if (mounted) setState(() => _lastError = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showConflicts() async {
    final conflicts = await _db.conflictQueue();
    if (!mounted || conflicts.isEmpty) return;
    for (final item in conflicts) {
      if (!mounted) return;
      Map<String, dynamic> data = {};
      try {
        final decoded = item.payloadJson;
        if (decoded.isNotEmpty && decoded != '{}') {
          data = Map<String, dynamic>.from(jsonDecode(decoded) as Map);
        }
      } catch (_) {
        // Некорректный payload — предложим принять серверное состояние.
      }
      final server = data['server'] is Map
          ? Map<String, dynamic>.from(data['server'] as Map)
          : null;
      final client = data['client'] is Map
          ? Map<String, dynamic>.from(data['client'] as Map)
          : null;
      final choice = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Конфликт версий ответа'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Этот ответ был изменён на сервере, пока вы работали '
                  'офлайн. Выберите, что оставить:',
                ),
                const SizedBox(height: 12),
                Text('На сервере: ${_describeState(server)}'),
                const SizedBox(height: 6),
                Text('На устройстве: ${_describeState(client)}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'server'),
              child: const Text('Принять серверное'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'local'),
              child: const Text('Оставить локальное'),
            ),
          ],
        ),
      );
      if (choice == null) continue;
      await AppServices.instance.syncService.resolveConflict(item.id, choice);
      if (choice == 'local') {
        await AppServices.instance.syncService.requestSync();
      }
    }
    if (!mounted) return;
    final data = _data;
    if (data != null) {
      await _applyQuestions(
        data,
        fromCache: _fromCache,
        cacheUpdatedAt: _cacheUpdatedAt,
        status: _inspectionStatus,
        keepScreenState: true,
      );
    }
  }

  String _describeState(Map<String, dynamic>? state) {
    if (state == null) return '—';
    final status = state['status']?.toString() ?? '—';
    final comment = state['comment']?.toString() ?? '';
    final na = state['na_subtype']?.toString() ?? '';
    final parts = <String>[status];
    if (na.isNotEmpty) parts.add('Н/П: $na');
    if (comment.isNotEmpty) parts.add('«$comment»');
    return parts.join(', ');
  }

  Widget? _buildPhotoSection(ChecklistQuestion question) {
    final state = _answers[question.itemId];
    if (state == null || !state.answered) return null;
    final flags = question.flags;
    final required = isPhotoRequiredForAnswer(
      status: state.status,
      photoRequiredYes: flags?.photoRequiredYes ?? false,
      photoRequiredNo: flags?.photoRequiredNo ?? false,
    );
    return PhotoSection(
      key: ValueKey('photo_${question.itemId}'),
      answerId: state.serverAnswerId,
      localAnswerId: _localId(question.itemId),
      required: required && !state.isAuto,
      readOnly: _readOnly || state.isAuto,
    );
  }

  int get _answeredCount => _answers.values.where((a) => a.answered).length;
  int get _totalCount => _data?.sections
          .fold<int>(0, (sum, s) => sum + s.questions.length) ??
      0;

  ScoringOutcome get _scoringOutcome {
    final data = _data;
    if (data == null) {
      return const ScoringOutcome(
        passed: 0,
        failed: 0,
        violations: 0,
        score: 0,
      );
    }
    final itemSection = <String, String>{};
    for (final section in data.sections) {
      for (final q in section.questions) {
        itemSection[q.itemId] = section.sectionId;
      }
    }
    final answers = <String, ({String? status, String? naSubtype})>{};
    _answers.forEach((itemId, state) {
      answers[itemId] = (status: state.status, naSubtype: state.naSubtype);
    });
    return calculateChecklistOutcome(
      answers: answers,
      itemSection: itemSection,
    );
  }

  int get _violations => _scoringOutcome.violations;
  int get _score => _scoringOutcome.score;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_data?.checklistName ?? 'Чек-лист'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.save_outlined),
              onPressed: _readOnly ? null : _save,
              tooltip: 'Сохранить локально',
            ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _data == null
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: _buildScoreBar(),
            ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }
    final data = _data;
    if (data == null) return const Center(child: Text('Нет данных'));
    if (data.sections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'В чек-листе нет пунктов',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _load,
                child: const Text('Обновить'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        12,
        12,
        12,
        120 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      children: [
        if (_data != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppHeader(
              icon: Icons.checklist_rtl,
              title: _data!.checklistName,
              subtitle:
                  'Прогресс сохраняется локально и синхронизируется автоматически.',
            ),
          ),
        if (_fromCache)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.cloud_off_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _cacheUpdatedAt == null
                        ? 'Показаны сохранённые данные (обновление в фоне)'
                        : 'Данные из кэша · обновлено '
                            '${DateFormat('dd.MM.yyyy HH:mm').format(_cacheUpdatedAt!.toLocal())}',
                  ),
                ),
              ],
            ),
          ),
        if (_conflicts.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Конфликты синхронизации: ${_conflicts.length}',
                  ),
                ),
                TextButton(
                  onPressed: _showConflicts,
                  child: const Text('Разрешить'),
                ),
              ],
            ),
          ),
        if (_readOnly)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _inspectionStatus == 'completed'
                        ? 'Инспекция завершена — редактирование недоступно'
                        : 'Инспекция не начата — начните её, чтобы заполнять чек-лист',
                  ),
                ),
              ],
            ),
          ),
        if (_lastError != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(_lastError!),
          ),
        ...data.sections.asMap().entries.map((entry) {
          final sectionIndex = entry.key;
          final section = entry.value;
          final isExpanded = _expanded.contains(section.sectionId);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              key: ValueKey(section.sectionId),
              initiallyExpanded: isExpanded,
              onExpansionChanged: (v) => setState(() {
                if (v) {
                  _expanded.add(section.sectionId);
                } else {
                  _expanded.remove(section.sectionId);
                }
              }),
              title: Text(
                '${sectionIndex + 1}. ${section.sectionName}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('${section.questions.length} пунктов'),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: section.questions
                  .map((q) => AnswerTile(
                        key: ValueKey(q.itemId),
                        question: q,
                        state: _answers[q.itemId] ?? AnswerState(),
                        controller: _controllers[q.itemId],
                        readOnly: _readOnly,
                        commentTouched: _commentTouched.contains(q.itemId),
                        onStatusChanged: (status) =>
                            _update(q.itemId, (s) => s.status = status),
                        onUndo: () {
                          _update(q.itemId, (s) {
                            s.status = null;
                            s.naSubtype = null;
                            s.comment = null;
                            s.serverAnswerId = null;
                          });
                          _commentTouched.remove(q.itemId);
                          // Очищаем контроллер после перестройки, чтобы
                          // при повторном выборе поля были пустыми.
                          final ctrl = _controllers[q.itemId];
                          if (ctrl != null) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (ctrl.text != '') ctrl.text = '';
                            });
                          }
                        },
                        onCommentChanged: (comment) {
                          _commentTouched.add(q.itemId);
                          _update(q.itemId, (s) => s.comment = comment);
                        },
                        onNaSelected: (subtype) => _update(q.itemId, (s) {
                          s.status = 'na';
                          s.naSubtype = subtype;
                        }),
                        onNaSubtypeChanged: (subtype) =>
                            _update(q.itemId, (s) => s.naSubtype = subtype),
                        photoSection: _buildPhotoSection(q),
                      ))
                  .toList(),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildScoreBar() {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Отвечено: $_answeredCount / $_totalCount    '
                  'Оценка: $_score%    Нарушений: $_violations',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: (_saving || _readOnly) ? null : _save,
                child: const Text('Сохранить локально'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
