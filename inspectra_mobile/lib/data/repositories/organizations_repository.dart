import 'dart:convert';

import 'package:uuid/uuid.dart';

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
  static const _uuid = Uuid();

  /// Справочники читаются из локальной БД (заполняются bootstrap/sync).
  /// Если локальный кэш пуст (например, пользователю привязали предприятие уже
  /// после bootstrap), пробуем подтянуть справочники с сервера; при отсутствии
  /// сети возвращаем пустой кэш без исключения.
  Future<List<Organization>> getOrganizations({
    bool forceRefresh = false,
    bool allowNetwork = true,
  }) async {
    final cached = await _db.select(_db.cachedOrganizations).get();
    List<Organization> fromCache() => cached
        .map((e) => Organization(id: e.id, name: e.name, isActive: e.isActive))
        .toList();
    if (!forceRefresh && cached.isNotEmpty) return fromCache();
    if (!allowNetwork) return fromCache();
    try {
      final items = await _api.getOrganizations();
      await _db.upsertOrganizations(items);
      return items;
    } catch (_) {
      return fromCache();
    }
  }

  Future<List<Enterprise>> getEnterprises({
    bool forceRefresh = false,
    bool allowNetwork = true,
  }) async {
    final cached = await _db.allEnterprises();
    List<Enterprise> fromCache() => cached
        .map((e) => Enterprise(
              id: e.id,
              name: e.name,
              address: e.address,
              organizationId: e.organizationId,
              isActive: e.isActive,
            ))
        .toList();
    if (!forceRefresh && cached.isNotEmpty) return fromCache();
    if (!allowNetwork) return fromCache();
    try {
      final items = await _api.getAllEnterprises();
      await _db.upsertEnterprises(items);
      return items;
    } catch (_) {
      return fromCache();
    }
  }

  Future<List<SubDepartment>> getDepartments(
    String enterpriseId, {
    bool forceRefresh = false,
    bool allowNetwork = true,
  }) async {
    final cached = await _db.departmentsOf(enterpriseId);
    List<SubDepartment> fromCache() => cached
        .map((e) => SubDepartment(
              id: e.id,
              name: e.name,
              enterpriseId: e.enterpriseId,
              parentId: e.parentId,
              orderIndex: e.orderIndex,
              isActive: e.isActive,
            ))
        .toList();
    if (!forceRefresh && cached.isNotEmpty) return fromCache();
    if (!allowNetwork) return fromCache();
    try {
      final items = await _api.getDepartments(enterpriseId);
      await _db.upsertDepartments(items);
      return items;
    } catch (_) {
      return fromCache();
    }
  }

  Future<List<ContractorOrganization>> getContractors({
    bool forceRefresh = false,
    bool allowNetwork = true,
  }) async {
    final cached = await _db.allContractors();
    List<ContractorOrganization> fromCache() => cached
        .map((e) => ContractorOrganization(
              id: e.id,
              name: e.name,
              address: e.address,
              isActive: e.isActive,
            ))
        .toList();
    if (!forceRefresh || !allowNetwork) return fromCache();
    try {
      final items = await _api.getContractors();
      await _db.clearContractors();
      await _db.upsertContractors(items);
      return items;
    } catch (_) {
      return fromCache();
    }
  }

  /// Создать подрядную организацию локально и поставить в очередь
  /// синхронизации. Работает без сети; серверный ID появится после sync.
  Future<ContractorOrganization> createContractor({
    required String name,
    String? address,
    String? inn,
    String? responsiblePerson,
    String? phone,
    String? email,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw StateError('Укажите название подрядной организации');
    }
    final trimmedAddress = address?.trim();
    final localId = 'local-contractor-${_uuid.v4()}';
    final created = ContractorOrganization(
      id: localId,
      name: trimmedName,
      address: (trimmedAddress == null || trimmedAddress.isEmpty)
          ? null
          : trimmedAddress,
      isActive: true,
    );
    await _db.upsertContractors([created]);
    await _db.enqueueContractorCreate(
      localId: localId,
      payloadJson: jsonEncode({
        'local_id': localId,
        'name': trimmedName,
        'address': address,
        'inn': inn,
        'responsible_person': responsiblePerson,
        'phone': phone,
        'email': email,
      }),
    );
    return created;
  }

  /// Отправить создание подрядной организации на сервер (из SyncService).
  Future<ContractorOrganization> createContractorOnServer({
    required String name,
    String? address,
    String? inn,
    String? responsiblePerson,
    String? phone,
    String? email,
  }) {
    return _api.createContractor(
      name: name,
      address: address,
      inn: inn,
      responsiblePerson: responsiblePerson,
      phone: phone,
      email: email,
    );
  }

  Future<List<ChecklistType>> getChecklistTypes({
    bool forceRefresh = false,
    bool allowNetwork = true,
  }) async {
    final cached = await _db.allChecklistTypes();
    List<ChecklistType> fromCache() => cached
        .map((e) => ChecklistType(
              id: e.id,
              code: e.code,
              name: e.name,
              description: e.description,
              isActive: e.isActive,
            ))
        .toList();
    if (!forceRefresh && cached.isNotEmpty) return fromCache();
    if (!allowNetwork) return fromCache();
    try {
      final items = await _typesApi.getChecklistTypes();
      await _db.upsertChecklistTypes(items);
      return items;
    } catch (_) {
      return fromCache();
    }
  }
}
