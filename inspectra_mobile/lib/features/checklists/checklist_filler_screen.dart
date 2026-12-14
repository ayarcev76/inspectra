import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/di/app_services.dart';
import '../../data/local/app_database.dart';
import '../../data/models/checklist_question.dart';
import '../../data/repositories/inspections_repository.dart';
import '../photos/photo_section.dart';
import 'answer_tile.dart';

/// Экран заполнения чек-листа (повторяет ChecklistFiller веб-интерфейса).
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

class _ChecklistFillerScreenState extends State<ChecklistFillerScreen> {
  late final InspectionsRepository _repo;
  late final AppDatabase _db;

  ChecklistQuestions? _data;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _lastError;
  String? _inspectionStatus;

  final Map<String, AnswerState> _answers = {};
  final Map<String, TextEditingController> _controllers = {};
  final Set<String> _expanded = {};
  final Set<String> _commentTouched = {};
  Timer? _debounce;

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
    _debounce?.cancel();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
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
      final data = await _repo.getQuestions(
        widget.inspectionId,
        widget.checklistId,
        forceRefresh: true,
      );
      for (final section in data.sections) {
        for (final q in section.questions) {
          if (q.answer != null) {
            _answers[q.itemId] = AnswerState(
              status: q.answer!.status,
              naSubtype: q.answer!.naSubtype,
              comment: q.answer!.comment,
              serverAnswerId: q.answer!.id,
            );
            // Создаём контроллер один раз для переиспользования.
            _controllers[q.itemId] =
                TextEditingController(text: q.answer!.comment);
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _data = data;
        _inspectionStatus = status;
        _loading = false;
        if (data.sections.isNotEmpty) {
          _expanded.add(data.sections.first.sectionId);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _onAnswerChanged() {
    if (!mounted) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), _save);
    setState(() {});
  }

  String _localId(String itemId) => '${widget.checklistId}:$itemId';

  void _update(String itemId, void Function(AnswerState s) mutate) {
    if (_readOnly) return;
    final state = _answers.putIfAbsent(itemId, () => AnswerState());
    mutate(state);
    // Офлайн-первый: сразу сохраняем ответ локально как «грязный».
    if (state.answered) {
      _db.upsertLocalAnswer(
        localId: _localId(itemId),
        inspectionChecklistId: widget.checklistId,
        checklistItemId: itemId,
        status: state.status!,
        naSubtype: state.naSubtype,
        comment: state.comment,
        // Не затираем уже синхронизированный ID ответа.
        serverAnswerId: state.serverAnswerId,
        dirty: true,
      );
    }
    _onAnswerChanged();
    // Синхронизируем контроллер ПОСЛЕ перестройки дерева, чтобы избежать
    // '_elements.contains(element)' при условном рендеринге TextField.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = _controllers[itemId];
      final s = _answers[itemId];
      if (ctrl != null && s != null && ctrl.text != s.comment) {
        ctrl.text = s.comment ?? '';
      }
    });
  }

  Future<void> _save() async {
    final data = _data;
    if (data == null || _saving) return;
    final payload = <Map<String, dynamic>>[];
    _answers.forEach((itemId, state) {
      if (state.answered) payload.add(state.toApiJson(itemId));
    });
    setState(() {
      _saving = true;
      _lastError = null;
    });
    try {
      final response = await _repo.saveAnswers(widget.checklistId, payload);
      for (final entry in response.answerIds.entries) {
        _answers.putIfAbsent(entry.key, () => AnswerState()).serverAnswerId =
            entry.value;
        await _db.markAnswerSynced(_localId(entry.key), entry.value);
      }
    } catch (e) {
      _lastError = e.toString();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget? _buildPhotoSection(ChecklistQuestion question) {
    final state = _answers[question.itemId];
    if (state == null || !state.answered) return null;
    final flags = question.flags;
    final required = state.status == 'fail' ||
        ((flags?.photoRequiredYes ?? false) && state.status == 'pass');
    return PhotoSection(
      answerId: state.serverAnswerId,
      localAnswerId: _localId(question.itemId),
      required: required,
      readOnly: _readOnly,
    );
  }

  int get _answeredCount => _answers.values.where((a) => a.answered).length;
  int get _violations =>
      _answers.values.where((a) => a.status == 'fail').length;
  int get _totalCount => _data?.sections
          .fold<int>(0, (sum, s) => sum + s.questions.length) ??
      0;
  int get _score {
    final passed = _answers.values.where((a) => a.status == 'pass').length;
    final scored = passed + _violations;
    return scored > 0 ? ((passed / scored) * 100).round() : 0;
  }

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
              tooltip: 'Сохранить',
            ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _data == null ? null : _buildScoreBar(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Повторить')),
          ],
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
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 120),
      children: [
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
        ...data.sections.map((section) {
          final isExpanded = _expanded.contains(section.sectionId);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              key: PageStorageKey(section.sectionId),
              initiallyExpanded: isExpanded,
              onExpansionChanged: (v) => setState(() {
                if (v) {
                  _expanded.add(section.sectionId);
                } else {
                  _expanded.remove(section.sectionId);
                }
              }),
              title: Text(
                section.sectionName,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('${section.questions.length} пунктов'),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: section.questions
                   .map((q) => AnswerTile(
                        question: q,
                        state: _answers[q.itemId] ?? AnswerState(),
                        controller: _controllers[q.itemId],
                        readOnly: _readOnly,
                        commentTouched: _commentTouched.contains(q.itemId),
                        onStatusChanged: (status) =>
                            _update(q.itemId, (s) => s.status = status),
                        onUndo: () => _update(q.itemId, (s) {
                          s.status = null;
                          s.naSubtype = null;
                          s.comment = null;
                        }),
                        onCommentChanged: (comment) {
                          _commentTouched.add(q.itemId);
                          _update(q.itemId, (s) => s.comment = comment);
                        },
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Отвечено: $_answeredCount / $_totalCount    '
                  'Оценка: $_score%    Нарушений: $_violations',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              ElevatedButton(
                onPressed: (_saving || _readOnly) ? null : _save,
                child: const Text('Сохранить'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

