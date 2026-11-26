import 'package:inspectra_mobile/models/checklist_models.dart';

class Inspection {
  final String id;
  final String enterpriseId;
  final String? departmentId;
  final String primaryInspectorId;
  final String? secondaryInspectorId;
  final String? workOrderNo;
  final List<String> checklistTypes;
  final String status;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? submittedAt;
  final DateTime createdAt;
  final int? score;
  final int? violationsCount;
  final String? source;

  Inspection({
    required this.id,
    required this.enterpriseId,
    this.departmentId,
    required this.primaryInspectorId,
    this.secondaryInspectorId,
    this.workOrderNo,
    required this.checklistTypes,
    required this.status,
    this.startedAt,
    this.completedAt,
    this.submittedAt,
    required this.createdAt,
    this.score,
    this.violationsCount,
    this.source,
  });

  factory Inspection.fromJson(Map<String, dynamic> json) {
    return Inspection(
      id: json['id'] ?? '',
      enterpriseId: json['enterprise_id'] ?? '',
      departmentId: json['department_id'],
      primaryInspectorId: json['primary_inspector_id'] ?? '',
      secondaryInspectorId: json['secondary_inspector_id'],
      workOrderNo: json['work_order_no'],
      checklistTypes: List<String>.from(json['checklist_types'] ?? []),
      status: json['status'] ?? 'draft',
      startedAt: json['started_at'] != null
          ? DateTime.parse(json['started_at'])
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
      submittedAt: json['submitted_at'] != null
          ? DateTime.parse(json['submitted_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      score: json['score'],
      violationsCount: json['violations_count'],
      source: json['source'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'enterprise_id': enterpriseId,
      'department_id': departmentId,
      'primary_inspector_id': primaryInspectorId,
      'secondary_inspector_id': secondaryInspectorId,
      'work_order_no': workOrderNo,
      'checklist_types': checklistTypes,
      'status': status,
      'started_at': startedAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'submitted_at': submittedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'score': score,
      'violations_count': violationsCount,
      'source': source,
    };
  }
}

class InspectionChecklist {
  final String id;
  final String inspectionId;
  final String checklistId;
  final String checklistType;
  final String status;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final List<ItemAnswer> answers;

  InspectionChecklist({
    required this.id,
    required this.inspectionId,
    required this.checklistId,
    required this.checklistType,
    required this.status,
    this.startedAt,
    this.completedAt,
    this.answers = const [],
  });

  factory InspectionChecklist.fromJson(Map<String, dynamic> json) {
    return InspectionChecklist(
      id: json['id'] ?? '',
      inspectionId: json['inspection_id'] ?? '',
      checklistId: json['checklist_id'] ?? '',
      checklistType: json['checklist_type'] ?? '',
      status: json['status'] ?? 'draft',
      startedAt: json['started_at'] != null
          ? DateTime.parse(json['started_at'])
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
      answers: (json['answers'] as List?)
          ?.map((a) => ItemAnswer(
                checklistItemId: a['checklist_item_id'] ?? '',
                status: AnswerStatus.values.firstWhere(
                  (e) => e.value == a['status'],
                  orElse: () => AnswerStatus.pass,
                ),
                naSubtype: a['na_subtype'],
                comment: a['comment'],
              ))
          .toList() ?? [],
    );
  }
}

enum InspectionStatus {
  draft('draft'),
  in_progress('in_progress'),
  completed('completed'),
  submitted('submitted'),
  closed('closed');

  final String value;
  const InspectionStatus(this.value);
}
