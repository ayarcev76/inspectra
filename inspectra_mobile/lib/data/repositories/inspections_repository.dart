import 'dart:convert';

import '../local/app_database.dart';
import '../models/answer.dart';
import '../models/checklist_question.dart';
import '../models/inspection.dart';
import '../remote/inspections_api.dart';

/// Инспекции и заполнение чек-листов с кэшированием.
class InspectionsRepository {
  InspectionsRepository({
    required InspectionsApi api,
    required AppDatabase db,
  })  : _api = api,
        _db = db;

  final InspectionsApi _api;
  final AppDatabase _db;

  Future<List<Inspection>> getInspections({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = await _db.allInspections();
      if (cached.isNotEmpty) {
        return Future.wait(cached.map(_cachedToInspection));
      }
    }
    try {
      final items = await _api.getInspections();
      for (final item in items) {
        await _db.upsertInspection(item);
      }
      return items;
    } catch (_) {
      final cached = await _db.allInspections();
      if (cached.isNotEmpty) {
        return Future.wait(cached.map(_cachedToInspection));
      }
      rethrow;
    }
  }

  Future<Inspection> getInspection(String id, {bool forceRefresh = false}) async {
    final cached = await _db.getInspection(id);
    if (!forceRefresh && cached != null) {
      return _cachedToInspection(cached);
    }
    try {
      final item = await _api.getInspection(id);
      await _db.upsertInspection(item);
      return item;
    } catch (_) {
      if (cached != null) return _cachedToInspection(cached);
      rethrow;
    }
  }

  Future<Inspection> createInspection({
    required String enterpriseId,
    String? departmentId,
    required List<String> checklistTypes,
    String? workplace,
  }) async {
    final item = await _api.createInspection(
      enterpriseId: enterpriseId,
      departmentId: departmentId,
      checklistTypes: checklistTypes,
      workplace: workplace,
    );
    await _db.upsertInspection(item);
    return item;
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

  /// Загрузить вопросы с сервера и обновить кэш.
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

  Future<ChecklistQuestions> getQuestions(
    String inspectionId,
    String checklistId,
    {bool forceRefresh = false}
  ) async {
    if (!forceRefresh) {
      final cached = await getCachedQuestions(checklistId);
      if (cached != null) return cached;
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
      checklists: checklists
          .map((cl) => InspectionChecklist(
                id: cl.id,
                inspectionId: cl.inspectionId,
                checklistTypeCode: cl.checklistTypeCode,
                status: cl.status ?? '',
                checklistName: cl.checklistName,
              ))
          .toList(),
    );
  }

  Map<String, dynamic> _questionsToJson(ChecklistQuestions q) => {
        'checklist_id': q.checklistId,
        'checklist_type_code': q.checklistTypeCode,
        'checklist_name': q.checklistName,
        'sections': q.sections
            .map((s) => {
                  'section_id': s.sectionId,
                  'section_name': s.sectionName,
                  'order_index': s.orderIndex,
                  'description': s.description,
                  'questions': s.questions
                      .map((item) => {
                            'item_id': item.itemId,
                            'section_name': item.sectionName,
                            'section_order': item.sectionOrder,
                            'question': item.question,
                            'order_index': item.orderIndex,
                            'item_number': item.itemNumber,
                            'category': item.category,
                            'flags': item.flags == null
                                ? null
                                : {
                                    'stop_work': item.flags!.stopWork,
                                    'gross_violation': item.flags!.grossViolation,
                                    'photo_required_yes': item.flags!.photoRequiredYes,
                                    'photo_required_no': item.flags!.photoRequiredNo,
                                    'allow_na': item.flags!.allowNa,
                                  },
                            'normative_refs': item.normativeRefs
                                .map((n) => {
                                      'id': n.id,
                                      'normative_doc': n.normativeDoc,
                                      'normative_clause': n.normativeClause,
                                      'normative_text': n.normativeText,
                                    })
                                .toList(),
                            'time_estimate': item.timeEstimate == null
                                ? null
                                : {
                                    'estimated_seconds':
                                        item.timeEstimate!.estimatedSeconds,
                                    'weight': item.timeEstimate!.weight,
                                  },
                            'answer': item.answer == null
                                ? null
                                : {
                                    'id': item.answer!.id,
                                    'inspection_checklist_id':
                                        item.answer!.inspectionChecklistId,
                                    'checklist_item_id': item.answer!.checklistItemId,
                                    'status': item.answer!.status,
                                    'na_subtype': item.answer!.naSubtype,
                                    'comment': item.answer!.comment,
                                    'is_offline': item.answer!.isOffline,
                                    'synced_at': item.answer!.syncedAt
                                        ?.toUtc()
                                        .toIso8601String(),
                                    'updated_at': item.answer!.updatedAt
                                        ?.toUtc()
                                        .toIso8601String(),
                                    'client_answer_id':
                                        item.answer!.clientAnswerId,
                                  },
                          })
                      .toList(),
                })
            .toList(),
      };
}
