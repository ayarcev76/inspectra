import '../../core/network/api_client.dart';
import '../models/checklist_type.dart';

/// Эндпоинты типов чек-листов (`/checklist-types`).
class ChecklistTypesApi {
  ChecklistTypesApi(this._client);

  final ApiClient _client;

  Future<List<ChecklistType>> getChecklistTypes() async {
    final response = await _client.send(() => _client.dio.get(
          '/checklist-types/',
          queryParameters: {'is_active': true},
        ));
    final data = response.data;
    final list = data is List ? data : (data['items'] as List? ?? const []);
    return list
        .map((e) => ChecklistType.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
