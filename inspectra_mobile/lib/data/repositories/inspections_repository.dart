import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../local/app_database.dart';
import '../local/template_questions.dart';
import '../models/answer.dart';
import '../models/checklist_question.dart';
import '../models/inspection.dart';
import '../models/template.dart';
import '../remote/inspections_api.dart';

/// Инспекции и заполнение чек-листов.
///
/// Экранные операции работают только с локальной БД (офлайн-первый режим).
/// Сеть используется лишь в методах явной синхронизации ([createInspection]
/// создаёт инспекцию локально, отправка идёт через [SyncService]).
class InspectionsRepository {
  InspectionsRepository({
    required InspectionsApi api,
    required AppDatabase db,
  })  : _api = api,
        _db = db;

  final InspectionsApi _api;
  final AppDatabase _db;
  static const _uuid = Uuid();

  Future<List<Inspection>> getInspections({bool forceRefresh = false}) async {
    if (forceRefresh) {
      final items = await _api.getInspections();
      for (final item in items) {
        await _db.applyServerInspection(item, fullSnapshot: false);
      }
      return items;
    }
    final cached = await _db.allInspections();
    return Future.wait(cached.map(_cachedToInspection));
  }

  Future<Inspection> getInspection(String id, {bool forceRefresh = false}) async {
    if (forceRefresh) {
      final item = await _api.getInspection(id);
      await _db.applyServerInspection(item, fullSnapshot: false);
      return item;
    }
    final cached = await _db.getInspection(id);
    if (cached == null) {
      throw StateError('Инспекция не найдена в локальном хранилище');
    }
    return _cachedToInspection(cached);
  }

  /// Создать инспекцию локально из сохранённых шаблонов.
  ///
  /// Серверный `id` будет тем же UUID (клиентский `client_uuid`), поэтому
  /// локальные ссылки не требуют переназначения после синхронизации.
  Future<Inspection> createInspection({
    required String enterpriseId,
    String? departmentId,
    required List<String> checklistTypes,
    String? workplace,
  }) async {
    final types = List<String>.from(checklistTypes);
    if (!types.contains('workspace')) {
      types.add('workspace');
    }

    final inspectionId = _uuid.v4();
    final now = DateTime.now();
    final checklistIds = {for (final type in types) type: _uuid.v4()};

    final checklists = <InspectionChecklist>[];
    final templates = <String, ChecklistTemplate?>{};
    for (final type in types) {
      final template =
          await _db.findTemplateForChecklist(typeCode: type);
      if (template == null && type != 'workspace') {
        throw StateError(
          'Нет сохранённого шаблона чек-листа для типа «$type». '
          'Подключитесь к сети и выполните синхронизацию.',
        );
      }
      templates[type] = template;
      final clId = checklistIds[type]!;
      checklists.add(InspectionChecklist(
        id: clId,
        inspectionId: inspectionId,
        checklistId: template?.id,
        checklistTypeCode: type,
        status: 'draft',
        checklistName: template?.name,
      ));
    }

    final inspection = Inspection(
      id: inspectionId,
      enterpriseId: enterpriseId,
      departmentId: departmentId,
      primaryInspectorId: _db.currentUserId,
      checklistTypes: types,
      status: 'draft',
      workplace: workplace,
      createdAt: now,
      updatedAt: now,
      syncState: 'local',
      checklists: checklists,
    );

    await _db.upsertInspection(inspection, syncState: 'local');

    for (final cl in checklists) {
      final template = templates[cl.checklistTypeCode];
      final ChecklistQuestions questions = template == null
          ? ChecklistQuestions(
              checklistId: cl.id,
              checklistTypeCode: cl.checklistTypeCode,
              checklistName: cl.checklistName ?? cl.checklistTypeCode,
              sections: const [],
            )
          : buildQuestionsFromTemplate(
              template: template,
              checklistId: cl.id,
              checklistName: cl.checklistName ?? template.name,
              checklistTypeCode: cl.checklistTypeCode,
            );
      await _db.cacheQuestions(
        cl.id,
        jsonEncode(checklistQuestionsToJson(questions)),
      );
    }

    return inspection;
  }

  /// Создать инспекцию на сервере (используется SyncService при отправке
  /// офлайн-созданной инспекции, с клиентским UUID для идемпотентности).
  Future<Inspection> createInspectionOnServer({
    required String clientUuid,
    required String enterpriseId,
    String? departmentId,
    required List<String> checklistTypes,
    Map<String, String>? clientChecklistIds,
    String? workplace,
  }) async {
    return _api.createInspection(
      enterpriseId: enterpriseId,
      departmentId: departmentId,
      checklistTypes: checklistTypes,
      workplace: workplace,
      clientUuid: clientUuid,
      clientChecklistIds: clientChecklistIds,
    );
  }

  Future<Inspection> startInspection(String id) async {
    final item = await _api.startInspection(id);
    await _db.upsertInspection(item);
    return item;
  }

  Future<Inspection> completeInspection(String id) async {
    final item = await _api.completeInspection(id);
    await _db.upsertInspection(item);
    return item;
  }

  /// Вопросы из локального кэша (без сети). Возвращает null, если кэша нет.
  Future<ChecklistQuestions?> getCachedQuestions(String checklistId) async {
    final row = await _db.getCachedQuestion(checklistId);
    if (row == null) return null;
    return ChecklistQuestions.fromJson(
      Map<String, dynamic>.from(jsonDecode(row.payloadJson) as Map),
    );
  }

  /// Время последнего обновления кэша вопросов.
  Future<DateTime?> getCachedQuestionsUpdatedAt(String checklistId) async {
    final row = await _db.getCachedQuestion(checklistId);
    return row?.updatedAt;
  }

  /// Загрузить вопросы с сервера и обновить кэш (явное обновление).
  Future<ChecklistQuestions> refreshQuestions(
    String inspectionId,
    String checklistId,
  ) async {
    final questions = await _api.getQuestions(inspectionId, checklistId);
    await _db.cacheQuestions(
      checklistId,
      jsonEncode(_questionsToJson(questions)),
    );
    return questions;
  }

  /// Вопросы локально: кэш, а при его отсутствии — сборка из локального
  /// шаблона соответствующего чек-листа (без сетевых вызовов).
  Future<ChecklistQuestions?> getLocalQuestions(
    String inspectionId,
    String checklistId,
  ) async {
    final checklists = await _db.checklistsOf(inspectionId);
    CachedChecklist? row;
    for (final cl in checklists) {
      if (cl.id == checklistId) {
        row = cl;
        break;
      }
    }
    final cached = await getCachedQuestions(checklistId);
    if (cached != null) {
      // Кэш вопросов мог быть сохранён до появления зависимостей —
      // подтягиваем их из актуального локального шаблона.
      if (cached.dependencies.isEmpty && row != null) {
        final template = await _db.findTemplateForChecklist(
          templateId: row.templateId,
          typeCode: row.checklistTypeCode,
        );
        if (template != null && template.dependencies.isNotEmpty) {
          final enriched = ChecklistQuestions(
            checklistId: cached.checklistId,
            checklistTypeCode: cached.checklistTypeCode,
            checklistName: cached.checklistName,
            sections: cached.sections,
            dependencies: template.dependencies,
          );
          await _db.cacheQuestions(
            checklistId,
            jsonEncode(checklistQuestionsToJson(enriched)),
          );
          return enriched;
        }
      }
      return cached;
    }
    if (row == null) return null;
    final template = await _db.findTemplateForChecklist(
      templateId: row.templateId,
      typeCode: row.checklistTypeCode,
    );
    if (template == null) return null;
    final questions = buildQuestionsFromTemplate(
      template: template,
      checklistId: row.id,
      checklistName: row.checklistName ?? template.name,
      checklistTypeCode: row.checklistTypeCode,
    );
    await _db.cacheQuestions(
      checklistId,
      jsonEncode(checklistQuestionsToJson(questions)),
    );
    return questions;
  }

  Future<ChecklistQuestions> getQuestions(
    String inspectionId,
    String checklistId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final local = await getLocalQuestions(inspectionId, checklistId);
      if (local != null) return local;
    }
    return refreshQuestions(inspectionId, checklistId);
  }

  Future<AnswerSaveResponse> saveAnswers(
    String inspectionChecklistId,
    List<Map<String, dynamic>> answers,
  ) {
    return _api.saveAnswers(inspectionChecklistId, answers);
  }

  Future<void> deleteAnswer(String inspectionChecklistId, String itemId) {
    return _api.deleteAnswer(inspectionChecklistId, itemId);
  }

  Future<Inspection> _cachedToInspection(CachedInspection c) async {
    final checklists = await _db.checklistsOf(c.id);
    return Inspection(
      id: c.id,
      inspectionNo: c.inspectionNo,
      enterpriseId: c.enterpriseId,
      departmentId: c.departmentId,
      primaryInspectorId: c.primaryInspectorId,
      checklistTypes: decodeChecklistTypes(c.checklistTypesJson),
      status: c.status,
      startedAt: c.startedAt,
      completedAt: c.completedAt,
      createdAt: c.createdAt,
      score: c.score,
      violationsCount: c.violationsCount,
      source: c.source,
      workplace: c.workplace,
      updatedAt: c.serverUpdatedAt,
      syncState: c.syncState,
      checklists: checklists
          .map((cl) => InspectionChecklist(
                id: cl.id,
                inspectionId: cl.inspectionId,
                checklistId: cl.templateId,
                checklistTypeCode: cl.checklistTypeCode,
                status: cl.status ?? '',
                checklistName: cl.checklistName,
              ))
          .toList(),
    );
  }

  Map<String, dynamic> _questionsToJson(ChecklistQuestions q) {
    return checklistQuestionsToJson(q);
  }
}
