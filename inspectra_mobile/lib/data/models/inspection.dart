import 'answer.dart';

/// Чек-лист в составе инспекции.
class InspectionChecklist {
  InspectionChecklist({
    required this.id,
    required this.inspectionId,
    this.checklistId,
    required this.checklistTypeCode,
    required this.status,
    this.startedAt,
    this.completedAt,
    this.checklistName,
    this.answers = const [],
  });

  final String id;
  final String inspectionId;
  final String? checklistId;
  final String checklistTypeCode;
  final String status;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? checklistName;
  final List<InspectionItemAnswer> answers;

  factory InspectionChecklist.fromJson(Map<String, dynamic> json) =>
      InspectionChecklist(
        id: json['id'].toString(),
        inspectionId: (json['inspection_id'] ?? '').toString(),
        checklistId: json['checklist_id']?.toString(),
        checklistTypeCode: (json['checklist_type_code'] ?? '').toString(),
        status: (json['status'] ?? '').toString(),
        startedAt: json['started_at'] != null
            ? DateTime.tryParse(json['started_at'].toString())
            : null,
        completedAt: json['completed_at'] != null
            ? DateTime.tryParse(json['completed_at'].toString())
            : null,
        checklistName: json['checklist_name']?.toString(),
        answers: (json['answers'] as List?)
                ?.map((e) =>
                    InspectionItemAnswer.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}

/// Инспекция (набор чек-листов по объекту).
class Inspection {
  Inspection({
    required this.id,
    this.inspectionNo,
    required this.enterpriseId,
    this.departmentId,
    required this.primaryInspectorId,
    this.checklistTypes = const [],
    required this.status,
    this.startedAt,
    this.completedAt,
    this.submittedAt,
    this.createdAt,
    this.score,
    this.violationsCount,
    this.source,
    this.workplace,
    this.updatedAt,
    this.syncState = 'synced',
    this.checklists = const [],
  });

  final String id;
  final String? inspectionNo;
  final String enterpriseId;
  final String? departmentId;
  final String primaryInspectorId;
  final List<String> checklistTypes;
  final String status;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? submittedAt;
  final DateTime? createdAt;
  final int? score;
  final int? violationsCount;
  final String? source;
  final String? workplace;
  final DateTime? updatedAt;
  final String syncState;
  final List<InspectionChecklist> checklists;

  bool get isLocalOnly => syncState == 'local';

  factory Inspection.fromJson(Map<String, dynamic> json) => Inspection(
        id: json['id'].toString(),
        inspectionNo: json['inspection_no']?.toString(),
        enterpriseId: (json['enterprise_id'] ?? '').toString(),
        departmentId: json['department_id']?.toString(),
        primaryInspectorId: (json['primary_inspector_id'] ?? '').toString(),
        checklistTypes: (json['checklist_types'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        status: (json['status'] ?? '').toString(),
        startedAt: json['started_at'] != null
            ? DateTime.tryParse(json['started_at'].toString())
            : null,
        completedAt: json['completed_at'] != null
            ? DateTime.tryParse(json['completed_at'].toString())
            : null,
        submittedAt: json['submitted_at'] != null
            ? DateTime.tryParse(json['submitted_at'].toString())
            : null,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString())
            : null,
        score: (json['score'] as num?)?.toInt(),
        violationsCount: (json['violations_count'] as num?)?.toInt(),
        source: json['source']?.toString(),
        workplace: json['workplace']?.toString(),
        updatedAt: json['updated_at'] != null
            ? DateTime.tryParse(json['updated_at'].toString())
            : null,
        checklists: (json['checklists'] as List?)
                ?.map((e) =>
                    InspectionChecklist.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'inspection_no': inspectionNo,
        'enterprise_id': enterpriseId,
        'department_id': departmentId,
        'primary_inspector_id': primaryInspectorId,
        'checklist_types': checklistTypes,
        'status': status,
        'started_at': startedAt?.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
        'submitted_at': submittedAt?.toIso8601String(),
        'created_at': createdAt?.toIso8601String(),
        'score': score,
        'violations_count': violationsCount,
        'source': source,
        'workplace': workplace,
        'updated_at': updatedAt?.toIso8601String(),
      };
}
