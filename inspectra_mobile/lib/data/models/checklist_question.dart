import 'answer.dart';

/// Нормативная ссылка к пункту чек-листа.
class NormativeRef {
  NormativeRef({
    required this.id,
    this.normativeDoc,
    this.normativeClause,
    this.normativeText,
  });

  final String id;
  final String? normativeDoc;
  final String? normativeClause;
  final String? normativeText;

  factory NormativeRef.fromJson(Map<String, dynamic> json) => NormativeRef(
        id: json['id'].toString(),
        normativeDoc: json['normative_doc']?.toString(),
        normativeClause: json['normative_clause']?.toString(),
        normativeText: json['normative_text']?.toString(),
      );
}

/// Флаги пункта чек-листа (остановка работ, грубое нарушение, фото и т.д.).
class ItemFlags {
  ItemFlags({
    this.stopWork = false,
    this.grossViolation = false,
    this.safetyRuleId,
    this.photoRequiredYes = false,
    this.photoRequiredNo = false,
    this.allowNa = false,
  });

  final bool stopWork;
  final bool grossViolation;
  final String? safetyRuleId;
  final bool photoRequiredYes;
  final bool photoRequiredNo;
  final bool allowNa;

  factory ItemFlags.fromJson(Map<String, dynamic> json) => ItemFlags(
        stopWork: json['stop_work'] as bool? ?? false,
        grossViolation: json['gross_violation'] as bool? ?? false,
        safetyRuleId: json['safety_rule_id']?.toString(),
        photoRequiredYes: json['photo_required_yes'] as bool? ?? false,
        photoRequiredNo: json['photo_required_no'] as bool? ?? false,
        allowNa: json['allow_na'] as bool? ?? false,
      );
}

/// Оценка времени выполнения пункта.
class TimeEstimate {
  TimeEstimate({this.estimatedSeconds, this.weight});

  final int? estimatedSeconds;
  final double? weight;

  factory TimeEstimate.fromJson(Map<String, dynamic> json) => TimeEstimate(
        estimatedSeconds: (json['estimated_seconds'] as num?)?.toInt(),
        weight: (json['weight'] as num?)?.toDouble(),
      );

  int get minutes => ((estimatedSeconds ?? 15) / 60).ceil();
}

/// Вопрос (пункт) чек-листа с флагами, ссылками и существующим ответом.
class ChecklistQuestion {
  ChecklistQuestion({
    required this.itemId,
    required this.sectionName,
    required this.sectionOrder,
    required this.question,
    required this.orderIndex,
    this.itemNumber,
    this.category,
    this.flags,
    this.normativeRefs = const [],
    this.timeEstimate,
    this.answer,
  });

  final String itemId;
  final String sectionName;
  final int sectionOrder;
  final String question;
  final int orderIndex;
  final String? itemNumber;
  final String? category;
  final ItemFlags? flags;
  final List<NormativeRef> normativeRefs;
  final TimeEstimate? timeEstimate;
  final InspectionItemAnswer? answer;

  factory ChecklistQuestion.fromJson(Map<String, dynamic> json) =>
      ChecklistQuestion(
        itemId: json['item_id'].toString(),
        sectionName: (json['section_name'] ?? '').toString(),
        sectionOrder: (json['section_order'] as num?)?.toInt() ?? 0,
        question: (json['question'] ?? '').toString(),
        orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
        itemNumber: json['item_number']?.toString(),
        category: json['category']?.toString(),
        flags: json['flags'] is Map
            ? ItemFlags.fromJson(Map<String, dynamic>.from(json['flags'] as Map))
            : null,
        normativeRefs: (json['normative_refs'] as List?)
                ?.map((e) =>
                    NormativeRef.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
        timeEstimate: json['time_estimate'] is Map
            ? TimeEstimate.fromJson(
                Map<String, dynamic>.from(json['time_estimate'] as Map))
            : null,
        answer: json['answer'] is Map
            ? InspectionItemAnswer.fromJson(
                Map<String, dynamic>.from(json['answer'] as Map))
            : null,
      );
}

/// Группа вопросов (секция чек-листа).
class SectionGroup {
  SectionGroup({
    required this.sectionId,
    required this.sectionName,
    required this.orderIndex,
    this.description,
    this.questions = const [],
  });

  final String sectionId;
  final String sectionName;
  final int orderIndex;
  final String? description;
  final List<ChecklistQuestion> questions;

  factory SectionGroup.fromJson(Map<String, dynamic> json) => SectionGroup(
        sectionId: json['section_id'].toString(),
        sectionName: (json['section_name'] ?? '').toString(),
        orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
        description: json['description']?.toString(),
        questions: (json['questions'] as List?)
                ?.map((e) =>
                    ChecklistQuestion.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}

/// Зависимость пункта чек-листа от ответа на другой пункт.
class ChecklistDependency {
  ChecklistDependency({
    this.id,
    required this.triggerItemId,
    required this.dependentItemId,
    this.triggerStatus = 'fail',
    required this.autoStatus,
    this.autoNaSubtype,
  });

  final String? id;
  final String triggerItemId;
  final String dependentItemId;
  final String triggerStatus;
  final String autoStatus;
  final String? autoNaSubtype;

  factory ChecklistDependency.fromJson(Map<String, dynamic> json) =>
      ChecklistDependency(
        id: json['id']?.toString(),
        triggerItemId: json['trigger_item_id'].toString(),
        dependentItemId: json['dependent_item_id'].toString(),
        triggerStatus: (json['trigger_status'] ?? 'fail').toString(),
        autoStatus: json['auto_status'].toString(),
        autoNaSubtype: json['auto_na_subtype']?.toString(),
      );
}

/// Полный чек-лист с секциями и вопросами для заполнения.
class ChecklistQuestions {
  ChecklistQuestions({
    required this.checklistId,
    required this.checklistTypeCode,
    required this.checklistName,
    this.sections = const [],
    this.dependencies = const [],
  });

  final String checklistId;
  final String checklistTypeCode;
  final String checklistName;
  final List<SectionGroup> sections;
  final List<ChecklistDependency> dependencies;

  factory ChecklistQuestions.fromJson(Map<String, dynamic> json) =>
      ChecklistQuestions(
        checklistId: json['checklist_id'].toString(),
        checklistTypeCode: (json['checklist_type_code'] ?? '').toString(),
        checklistName: (json['checklist_name'] ?? '').toString(),
        sections: (json['sections'] as List?)
                ?.map((e) => SectionGroup.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
        dependencies: (json['dependencies'] as List?)
                ?.map((e) => ChecklistDependency.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}
