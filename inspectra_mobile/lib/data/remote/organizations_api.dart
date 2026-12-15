import '../../core/network/api_client.dart';
import '../models/organization.dart';

/// Эндпоинты организаций, предприятий и подразделений.
class OrganizationsApi {
  OrganizationsApi(this._client);

  final ApiClient _client;

  /// Список организаций (`GET /organizations/`, только для admin).
  Future<List<Organization>> getOrganizations() async {
    final response =
        await _client.send(() => _client.dio.get('/organizations/'));
    final data = response.data;
    final list = data is List ? data : (data['items'] as List? ?? const []);
    return list
        .map((e) => Organization.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Все предприятия (`GET /enterprises/`).
  Future<List<Enterprise>> getAllEnterprises() async {
    final response =
        await _client.send(() => _client.dio.get('/enterprises/'));
    final data = response.data;
    final list = data is List ? data : (data['items'] as List? ?? const []);
    return list
        .map((e) => Enterprise.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Предприятия конкретной организации (`GET /organizations/{id}/enterprises`).
  Future<List<Enterprise>> getEnterprisesOf(String organizationId) async {
    final response = await _client.send(() => _client.dio
        .get('/organizations/$organizationId/enterprises'));
    final data = response.data;
    final list = data is List ? data : (data['items'] as List? ?? const []);
    return list
        .map((e) => Enterprise.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Подразделения предприятия (`GET /organizations/enterprises/{id}/departments`).
  Future<List<SubDepartment>> getDepartments(String enterpriseId) async {
    final response = await _client.send(() => _client.dio
        .get('/organizations/enterprises/$enterpriseId/departments'));
    final data = response.data;
    final list = data is List ? data : (data['items'] as List? ?? const []);
    return list
        .map((e) => SubDepartment.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
