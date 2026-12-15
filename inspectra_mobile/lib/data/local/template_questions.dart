import '../models/answer.dart';
import '../models/checklist_question.dart';
import '../models/template.dart';

/// Построить вопросы чек-листа из локального шаблона (без сети).
ChecklistQuestions buildQuestionsFromTemplate({
  required ChecklistTemplate template,
  required String checklistId,
  required String checklistName,
  String? checklistTypeCode,
  Map<String, InspectionItemAnswer> serverAnswers = const {},
}) {
  final sections = [...template.sections]
    ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
  final groups = <SectionGroup>[];
  for (var s = 0; s < sections.length; s++) {
    final section = sections[s];
    final items = [...section.items]
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final questions = <ChecklistQuestion>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      questions.add(ChecklistQuestion(
        itemId: item.id,
        sectionName: section.name,
        sectionOrder: section.orderIndex,
        question: item.question,
        orderIndex: item.orderIndex,
        itemNumber: '${s + 1}.${i + 1}',
        category: item.category,
        flags: item.flags,
        normativeRefs: item.normativeRefs,
        timeEstimate: item.timeEstimate,
        answer: serverAnswers[item.id],
      ));
    }
    groups.add(SectionGroup(
      sectionId: section.id,
      sectionName: section.name,
      orderIndex: section.orderIndex,
      description: section.description,
      questions: questions,
    ));
  }
  return ChecklistQuestions(
    checklistId: checklistId,
    checklistTypeCode: checklistTypeCode ?? template.typeCode,
    checklistName: checklistName,
    sections: groups,
    dependencies: template.dependencies,
  );
}

/// Сериализовать вопросы в формат кэша `CachedQuestions.payloadJson`.
Map<String, dynamic> checklistQuestionsToJson(ChecklistQuestions q) => {
      'checklist_id': q.checklistId,
      'checklist_type_code': q.checklistTypeCode,
      'checklist_name': q.checklistName,
      'dependencies': q.dependencies
          .map((d) => {
                'id': d.id,
                'trigger_item_id': d.triggerItemId,
                'dependent_item_id': d.dependentItemId,
                'trigger_status': d.triggerStatus,
                'auto_status': d.autoStatus,
                'auto_na_subtype': d.autoNaSubtype,
              })
          .toList(),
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
                                  'safety_rule_id': item.flags!.safetyRuleId,
                                  'photo_required_yes':
                                      item.flags!.photoRequiredYes,
                                  'photo_required_no':
                                      item.flags!.photoRequiredNo,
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
                                  'checklist_item_id':
                                      item.answer!.checklistItemId,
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
                                  'is_auto': item.answer!.isAuto,
                                },
                        })
                    .toList(),
              })
          .toList(),
    };
