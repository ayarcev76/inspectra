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

  /// Подрядные организации (`GET /contractors/`).
  Future<List<ContractorOrganization>> getContractors() async {
    final response =
        await _client.send(() => _client.dio.get('/contractors/'));
    final data = response.data;
    final list = data is List ? data : (data['items'] as List? ?? const []);
    return list
        .map((e) => ContractorOrganization.fromJson(
            Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Добавить подрядную организацию (`POST /contractors/`).
  Future<ContractorOrganization> createContractor({
    required String name,
    String? address,
    String? inn,
    String? responsiblePerson,
    String? phone,
    String? email,
  }) async {
    final response = await _client.send(() => _client.dio.post(
          '/contractors/',
          data: {
            'name': name,
            'address': address,
            'inn': inn,
            'responsible_person': responsiblePerson,
            'phone': phone,
            'email': email,
          },
        ));
    return ContractorOrganization.fromJson(
        Map<String, dynamic>.from(response.data as Map));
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
