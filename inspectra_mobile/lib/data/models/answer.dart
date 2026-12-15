import 'photo.dart';

/// Ответ инспектора на пункт чек-листа.
class InspectionItemAnswer {
  InspectionItemAnswer({
    required this.id,
    required this.inspectionChecklistId,
    required this.checklistItemId,
    required this.status,
    this.naSubtype,
    this.comment,
    this.answeredAt,
    this.isOffline = false,
    this.syncedAt,
    this.updatedAt,
    this.clientAnswerId,
    this.isAuto = false,
    this.photos = const [],
  });

  final String id;
  final String inspectionChecklistId;
  final String checklistItemId;

  /// `pass` | `fail` | `na`
  final String status;
  final String? naSubtype;
  final String? comment;
  final DateTime? answeredAt;
  final bool isOffline;
  final DateTime? syncedAt;

  /// Версия ответа на сервере (используется как `base_updated_at`).
  final DateTime? updatedAt;
  final String? clientAnswerId;
  final bool isAuto;
  final List<InspectionPhoto> photos;

  factory InspectionItemAnswer.fromJson(Map<String, dynamic> json) =>
      InspectionItemAnswer(
        id: json['id'].toString(),
        inspectionChecklistId: (json['inspection_checklist_id'] ?? '').toString(),
        checklistItemId: (json['checklist_item_id'] ?? '').toString(),
        status: (json['status'] ?? '').toString(),
        naSubtype: json['na_subtype']?.toString(),
        comment: json['comment']?.toString(),
        answeredAt: json['answered_at'] != null
            ? DateTime.tryParse(json['answered_at'].toString())
            : null,
        isOffline: json['is_offline'] as bool? ?? false,
        syncedAt: json['synced_at'] != null
            ? DateTime.tryParse(json['synced_at'].toString())
            : null,
        updatedAt: json['updated_at'] != null
            ? DateTime.tryParse(json['updated_at'].toString())
            : null,
        clientAnswerId: json['client_answer_id']?.toString(),
        isAuto: json['is_auto'] as bool? ?? false,
        photos: (json['photos'] as List?)
                ?.map((e) =>
                    InspectionPhoto.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}

/// Результат сохранения ответов чек-листа.
class AnswerSaveResponse {
  AnswerSaveResponse({
    this.score = 0,
    this.violationsCount = 0,
    this.answeredCount = 0,
    this.totalCount = 0,
    this.warnings = const [],
    this.answerIds = const {},
    this.answerUpdatedAt = const {},
  });

  final int score;
  final int violationsCount;
  final int answeredCount;
  final int totalCount;
  final List<String> warnings;

  /// Соответствие `checklist_item_id -> answer_id` (для прикрепления фото).
  final Map<String, String> answerIds;

  /// Соответствие `checklist_item_id -> updated_at` серверной версии ответа.
  final Map<String, DateTime> answerUpdatedAt;

  factory AnswerSaveResponse.fromJson(Map<String, dynamic> json) =>
      AnswerSaveResponse(
        score: (json['score'] as num?)?.toInt() ?? 0,
        violationsCount: (json['violations_count'] as num?)?.toInt() ?? 0,
        answeredCount: (json['answered_count'] as num?)?.toInt() ?? 0,
        totalCount: (json['total_count'] as num?)?.toInt() ?? 0,
        warnings: (json['warnings'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        answerIds: (json['answer_ids'] as Map?)
                ?.map((k, v) => MapEntry(k.toString(), v.toString())) ??
            const {},
        answerUpdatedAt: (json['answer_updated_at'] as Map?)
                ?.map((k, v) => MapEntry(
                      k.toString(),
                      DateTime.tryParse(v.toString()),
                    ))
                .entries
                .where((e) => e.value != null)
                .fold<Map<String, DateTime>>(
                  {},
                  (map, e) => map..[e.key] = e.value!,
                ) ??
            const {},
      );
}
