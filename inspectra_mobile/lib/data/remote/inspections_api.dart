import '../../core/network/api_client.dart';
import '../models/answer.dart';
import '../models/checklist_question.dart';
import '../models/inspection.dart';

/// Эндпоинты инспекций и заполнения чек-листов (`/inspections`).
class InspectionsApi {
  InspectionsApi(this._client);

  final ApiClient _client;

  Future<List<Inspection>> getInspections({
    String? status,
    String? search,
    int? limit,
    int? skip,
  }) async {
    final response = await _client.send(() => _client.dio.get(
          '/inspections/',
          queryParameters: {
            'status': ?status,
            'search': ?search,
            'limit': ?limit,
            'skip': ?skip,
          },
        ));
    final data = response.data;
    final list = data is List ? data : (data['items'] as List? ?? const []);
    return list
        .map((e) => Inspection.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Inspection> getInspection(String id) async {
    final response =
        await _client.send(() => _client.dio.get('/inspections/$id'));
    return Inspection.fromJson(Map<String, dynamic>.from(response.data));
  }

  Future<Inspection> createInspection({
    required String enterpriseId,
    String? departmentId,
    String? contractorOrganizationId,
    List<Map<String, dynamic>>? workPermits,
    required List<String> checklistTypes,
    String? workplace,
    String source = 'mobile',
    String? clientUuid,
    Map<String, String>? clientChecklistIds,
  }) async {
    final response = await _client.send(() => _client.dio.post(
          '/inspections/',
          data: {
            'enterprise_id': enterpriseId,
            'department_id': departmentId,
            'contractor_organization_id': contractorOrganizationId,
            'work_permits': workPermits ?? const [],
            'checklist_types': checklistTypes,
            'workplace': workplace,
            'source': source,
            'client_uuid': ?clientUuid,
            'client_checklist_ids': ?clientChecklistIds,
          },
        ));
    return Inspection.fromJson(Map<String, dynamic>.from(response.data));
  }

  Future<Inspection> startInspection(String id) async {
    final response =
        await _client.send(() => _client.dio.post('/inspections/$id/start'));
    return Inspection.fromJson(Map<String, dynamic>.from(response.data));
  }

  Future<Inspection> completeInspection(String id) async {
    final response =
        await _client.send(() => _client.dio.post('/inspections/$id/complete'));
    return Inspection.fromJson(Map<String, dynamic>.from(response.data));
  }

  /// Вопросы чек-листа инспекции. `checklistId` — это ID InspectionChecklist.
  Future<ChecklistQuestions> getQuestions(
    String inspectionId,
    String checklistId,
  ) async {
    final response = await _client.send(() => _client.dio.get(
          '/inspections/$inspectionId/checklists/$checklistId/questions',
        ));
    return ChecklistQuestions.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  /// Пакетное сохранение ответов (также используется для офлайн-синхронизации).
  Future<AnswerSaveResponse> saveAnswers(
    String inspectionChecklistId,
    List<Map<String, dynamic>> answers,
  ) async {
    final response = await _client.send(() => _client.dio.post(
          '/inspections/checklists/$inspectionChecklistId/answers',
          data: {
            'inspection_checklist_id': inspectionChecklistId,
            'answers': answers,
          },
        ));
    return AnswerSaveResponse.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  /// Удалить (отменить) ответ на пункт чек-листа.
  Future<void> deleteAnswer(String inspectionChecklistId, String itemId) async {
    await _client.send(() => _client.dio.delete(
          '/inspections/checklists/$inspectionChecklistId/answers/$itemId',
        ));
  }
}
