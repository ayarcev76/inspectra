import '../local/app_database.dart';
import '../models/checklist_type.dart';
import '../models/organization.dart';
import '../remote/checklist_types_api.dart';
import '../remote/organizations_api.dart';

/// Справочники с кэшированием в локальную БД.
class OrganizationsRepository {
  OrganizationsRepository({
    required OrganizationsApi api,
    required ChecklistTypesApi checklistTypesApi,
    required AppDatabase db,
  })  : _api = api,
        _typesApi = checklistTypesApi,
        _db = db;

  final OrganizationsApi _api;
  final ChecklistTypesApi _typesApi;
  final AppDatabase _db;

  /// Справочники читаются из локальной БД (заполняются bootstrap/sync).
  Future<List<Organization>> getOrganizations({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = await _db.select(_db.cachedOrganizations).get();
      return cached
          .map((e) => Organization(id: e.id, name: e.name, isActive: e.isActive))
          .toList();
    }
    final items = await _api.getOrganizations();
    await _db.upsertOrganizations(items);
    return items;
  }

  Future<List<Enterprise>> getEnterprises({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = await _db.allEnterprises();
      return cached
          .map((e) => Enterprise(
                id: e.id,
                name: e.name,
                address: e.address,
                organizationId: e.organizationId,
                isActive: e.isActive,
              ))
          .toList();
    }
    final items = await _api.getAllEnterprises();
    await _db.upsertEnterprises(items);
    return items;
  }

  Future<List<SubDepartment>> getDepartments(
    String enterpriseId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = await _db.departmentsOf(enterpriseId);
      return cached
          .map((e) => SubDepartment(
                id: e.id,
                name: e.name,
                enterpriseId: e.enterpriseId,
                parentId: e.parentId,
                orderIndex: e.orderIndex,
                isActive: e.isActive,
              ))
          .toList();
    }
    final items = await _api.getDepartments(enterpriseId);
    await _db.upsertDepartments(items);
    return items;
  }

  Future<List<ContractorOrganization>> getContractors(
      {bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = await _db.allContractors();
      return cached
          .map((e) => ContractorOrganization(
                id: e.id,
                name: e.name,
                address: e.address,
                isActive: e.isActive,
              ))
          .toList();
    }
    final items = await _api.getContractors();
    await _db.clearContractors();
    await _db.upsertContractors(items);
    return items;
  }

  Future<ContractorOrganization> createContractor({
    required String name,
    String? address,
    String? inn,
    String? responsiblePerson,
    String? phone,
    String? email,
  }) async {
    final created = await _api.createContractor(
      name: name,
      address: address,
      inn: inn,
      responsiblePerson: responsiblePerson,
      phone: phone,
      email: email,
    );
    await _db.upsertContractors([created]);
    return created;
  }

  Future<List<ChecklistType>> getChecklistTypes({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = await _db.allChecklistTypes();
      return cached
          .map((e) => ChecklistType(
                id: e.id,
                code: e.code,
                name: e.name,
                description: e.description,
                isActive: e.isActive,
              ))
          .toList();
    }
    final items = await _typesApi.getChecklistTypes();
    await _db.upsertChecklistTypes(items);
    return items;
  }
}
