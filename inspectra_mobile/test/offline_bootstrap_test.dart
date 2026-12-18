import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/auth/token_storage.dart';
import 'package:inspectra_mobile/core/network/api_client.dart';
import 'package:inspectra_mobile/core/network/api_exception.dart';
import 'package:inspectra_mobile/data/local/app_database.dart';
import 'package:inspectra_mobile/data/models/answer.dart';
import 'package:inspectra_mobile/data/models/checklist_question.dart';
import 'package:inspectra_mobile/data/models/checklist_type.dart';
import 'package:inspectra_mobile/data/models/inspection.dart';
import 'package:inspectra_mobile/data/models/organization.dart';
import 'package:inspectra_mobile/data/models/photo.dart';
import 'package:inspectra_mobile/data/models/template.dart';
import 'package:inspectra_mobile/data/models/user.dart';
import 'package:inspectra_mobile/data/remote/auth_api.dart';
import 'package:inspectra_mobile/data/remote/checklist_types_api.dart';
import 'package:inspectra_mobile/data/remote/inspections_api.dart';
import 'package:inspectra_mobile/data/remote/media_api.dart';
import 'package:inspectra_mobile/data/remote/mobile_api.dart';
import 'package:inspectra_mobile/data/remote/organizations_api.dart';
import 'package:inspectra_mobile/data/repositories/auth_repository.dart';
import 'package:inspectra_mobile/data/repositories/inspections_repository.dart';
import 'package:inspectra_mobile/data/repositories/media_repository.dart';
import 'package:inspectra_mobile/data/repositories/organizations_repository.dart';
import 'package:inspectra_mobile/features/auth/auth_provider.dart';
import 'package:inspectra_mobile/features/photos/photo_cache_service.dart';
import 'package:inspectra_mobile/features/sync/sync_service.dart';

String _jwt(DateTime expiry) {
  String enc(Map<String, dynamic> payload) =>
      base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '');
  final header = enc({'alg': 'HS256', 'typ': 'JWT'});
  final body = enc({
    'sub': 'user-a',
    'exp': expiry.millisecondsSinceEpoch ~/ 1000,
  });
  return '$header.$body.signature';
}

class _NoopInspectionsApi extends InspectionsApi {
  _NoopInspectionsApi() : super(ApiClient(tokenStorage: TokenStorage()));
}

class _NoopMediaApi extends MediaApi {
  _NoopMediaApi() : super(ApiClient(tokenStorage: TokenStorage()));
}

class _FakeMobileApi extends MobileApi {
  _FakeMobileApi() : super(ApiClient(tokenStorage: TokenStorage()));

  Map<String, dynamic>? bootstrapPayload;
  Object? bootstrapError;
  Map<String, dynamic>? syncPayload;
  String? lastSince;
  String? lastInspectionId;

  @override
  Future<Map<String, dynamic>> bootstrap() async {
    if (bootstrapError != null) throw bootstrapError!;
    return bootstrapPayload!;
  }

  @override
  Future<Map<String, dynamic>> sync({
    String? since,
    String? inspectionId,
  }) async {
    lastSince = since;
    lastInspectionId = inspectionId;
    return syncPayload!;
  }
}

class _FakeMediaRepository extends MediaRepository {
  _FakeMediaRepository() : super(api: _NoopMediaApi());

  List<int> bytes = [1, 2, 3];
  final Map<String, Object> downloadErrors = {};
  int uploads = 0;

  @override
  Future<List<int>> download(String photoId) async {
    final error = downloadErrors[photoId];
    if (error != null) throw error;
    return bytes;
  }

  @override
  Future<InspectionPhoto> upload({
    required String answerId,
    required String filePath,
    String? fileName,
    String? mimeType,
    double? latitude,
    double? longitude,
  }) async {
    uploads++;
    return InspectionPhoto(
      id: 'photo-up-$uploads',
      answerId: answerId,
      fileUrl: 'photos/photo-up-$uploads.jpg',
    );
  }
}

class _RecordingInspectionsRepository extends InspectionsRepository {
  _RecordingInspectionsRepository(AppDatabase db)
      : _dbRef = db,
        super(api: _NoopInspectionsApi(), db: db);

  final AppDatabase _dbRef;
  final List<String> calls = [];
  final List<String> createdClientUuids = [];
  final List<String?> createdContractorIds = [];
  final List<List<Map<String, dynamic>>> savedPayloads = [];
  ApiException? completeError;

  @override
  Future<Inspection> createInspectionOnServer({
    required String clientUuid,
    required String enterpriseId,
    String? departmentId,
    String? contractorOrganizationId,
    List<InspectionWorkPermit> workPermits = const [],
    required List<String> checklistTypes,
    Map<String, String>? clientChecklistIds,
    String? workplace,
  }) async {
    calls.add('create');
    createdClientUuids.add(clientUuid);
    createdContractorIds.add(contractorOrganizationId);
    final checklists = await _dbRef.checklistsOf(clientUuid);
    return Inspection(
      id: clientUuid,
      inspectionNo: 'INS-2026-0001',
      enterpriseId: enterpriseId,
      departmentId: departmentId,
      contractorOrganizationId: contractorOrganizationId,
      primaryInspectorId: 'user-a',
      checklistTypes: checklistTypes,
      status: 'draft',
      workplace: workplace,
      updatedAt: DateTime.utc(2026, 12, 2),
      checklists: checklists
          .map((c) => InspectionChecklist(
                id: c.id,
                inspectionId: clientUuid,
                checklistId: c.templateId,
                checklistTypeCode: c.checklistTypeCode,
                status: 'draft',
                checklistName: c.checklistName,
              ))
          .toList(),
    );
  }

  @override
  Future<Inspection> startInspection(String id) async {
    calls.add('start');
    final cached = await _dbRef.getInspection(id);
    final checklists = await _dbRef.checklistsOf(id);
    final inspection = Inspection(
      id: id,
      inspectionNo: cached?.inspectionNo ?? 'INS-2026-0001',
      enterpriseId: cached?.enterpriseId ?? 'ent-1',
      primaryInspectorId: 'user-a',
      checklistTypes: decodeChecklistTypes(cached?.checklistTypesJson ?? '[]'),
      status: 'in_progress',
      startedAt: DateTime.utc(2026, 12, 2),
      updatedAt: DateTime.utc(2026, 12, 2, 1),
      checklists: checklists
          .map((c) => InspectionChecklist(
                id: c.id,
                inspectionId: id,
                checklistId: c.templateId,
                checklistTypeCode: c.checklistTypeCode,
                status: 'in_progress',
                checklistName: c.checklistName,
              ))
          .toList(),
    );
    await _dbRef.upsertInspection(inspection);
    return inspection;
  }

  @override
  Future<Inspection> getInspection(String id, {bool forceRefresh = false}) async {
    if (!forceRefresh) return super.getInspection(id);
    final cached = await _dbRef.getInspection(id);
    return Inspection(
      id: id,
      inspectionNo: cached?.inspectionNo ?? 'INS-2026-0001',
      enterpriseId: cached?.enterpriseId ?? 'ent-1',
      primaryInspectorId: 'user-a',
      checklistTypes: decodeChecklistTypes(cached?.checklistTypesJson ?? '[]'),
      status: 'in_progress',
      updatedAt: DateTime.utc(2026, 12, 2, 1),
    );
  }

  @override
  Future<Inspection> completeInspection(String id) async {
    calls.add('complete');
    if (completeError != null) {
      throw completeError!;
    }
    final cached = await _dbRef.getInspection(id);
    final checklists = await _dbRef.checklistsOf(id);
    final inspection = Inspection(
      id: id,
      inspectionNo: cached?.inspectionNo ?? 'INS-2026-0001',
      enterpriseId: cached?.enterpriseId ?? 'ent-1',
      primaryInspectorId: 'user-a',
      checklistTypes: decodeChecklistTypes(cached?.checklistTypesJson ?? '[]'),
      status: 'completed',
      completedAt: DateTime.utc(2026, 12, 2, 2),
      updatedAt: DateTime.utc(2026, 12, 2, 2),
      checklists: checklists
          .map((c) => InspectionChecklist(
                id: c.id,
                inspectionId: id,
                checklistId: c.templateId,
                checklistTypeCode: c.checklistTypeCode,
                status: 'completed',
                checklistName: c.checklistName,
              ))
          .toList(),
    );
    await _dbRef.upsertInspection(inspection);
    return inspection;
  }

  @override
  Future<AnswerSaveResponse> saveAnswers(
    String inspectionChecklistId,
    List<Map<String, dynamic>> answers,
  ) async {
    calls.add('answer');
    savedPayloads.add(answers);
    return AnswerSaveResponse(
      answerIds: {
        for (final a in answers)
          a['checklist_item_id'].toString(): 'srv-answer-${a['checklist_item_id']}',
      },
      answerUpdatedAt: {
        for (final a in answers)
          a['checklist_item_id'].toString(): DateTime.utc(2026, 12, 2, 3),
      },
    );
  }
}

class _RecordingOrganizationsApi extends OrganizationsApi {
  _RecordingOrganizationsApi() : super(ApiClient(tokenStorage: TokenStorage()));

  final List<Map<String, dynamic>> createdPayloads = [];
  final List<ContractorOrganization> serverContractors = [];

  @override
  Future<List<ContractorOrganization>> getContractors() async {
    return List<ContractorOrganization>.from(serverContractors);
  }

  @override
  Future<ContractorOrganization> createContractor({
    required String name,
    String? address,
    String? inn,
    String? responsiblePerson,
    String? phone,
    String? email,
  }) async {
    createdPayloads.add({
      'name': name,
      'address': address,
      'inn': inn,
      'responsible_person': responsiblePerson,
      'phone': phone,
      'email': email,
    });
    final contractor = ContractorOrganization(
      id: 'srv-contractor-${createdPayloads.length}',
      name: name,
      address: address,
    );
    serverContractors.add(contractor);
    return contractor;
  }
}

class _FailingOrganizationsApi extends OrganizationsApi {
  _FailingOrganizationsApi() : super(ApiClient(tokenStorage: TokenStorage()));

  int calls = 0;
  ApiException get _error =>
      ApiException('Нет соединения', isNetworkError: true);

  @override
  Future<List<Organization>> getOrganizations() async {
    calls++;
    throw _error;
  }

  @override
  Future<List<Enterprise>> getAllEnterprises() async {
    calls++;
    throw _error;
  }

  @override
  Future<List<ContractorOrganization>> getContractors() async {
    calls++;
    throw _error;
  }

  @override
  Future<List<SubDepartment>> getDepartments(String enterpriseId) async {
    calls++;
    throw _error;
  }
}

class _FailingChecklistTypesApi extends ChecklistTypesApi {
  _FailingChecklistTypesApi()
      : super(ApiClient(tokenStorage: TokenStorage()));

  int calls = 0;

  @override
  Future<List<ChecklistType>> getChecklistTypes() async {
    calls++;
    throw ApiException('Нет соединения', isNetworkError: true);
  }
}

class _FailingInspectionsRepository extends InspectionsRepository {
  _FailingInspectionsRepository(AppDatabase db)
      : super(api: _NoopInspectionsApi(), db: db);

  int networkCalls = 0;
  ApiException get _error =>
      ApiException('Нет соединения', isNetworkError: true);

  @override
  Future<Inspection> createInspectionOnServer({
    required String clientUuid,
    required String enterpriseId,
    String? departmentId,
    String? contractorOrganizationId,
    List<InspectionWorkPermit> workPermits = const [],
    required List<String> checklistTypes,
    Map<String, String>? clientChecklistIds,
    String? workplace,
  }) async {
    networkCalls++;
    throw _error;
  }

  @override
  Future<Inspection> startInspection(String id) async {
    networkCalls++;
    throw _error;
  }

  @override
  Future<Inspection> completeInspection(String id) async {
    networkCalls++;
    throw _error;
  }

  @override
  Future<AnswerSaveResponse> saveAnswers(
    String inspectionChecklistId,
    List<Map<String, dynamic>> answers,
  ) async {
    networkCalls++;
    throw _error;
  }
}

ChecklistTemplate _template() => ChecklistTemplate(
      id: 'tpl-1',
      name: 'Рабочее место',
      typeCode: 'workspace',
      version: 1,
      sections: [
        TemplateSection(
          id: 'sec-1',
          name: 'Раздел 1',
          orderIndex: 1,
          items: [
            TemplateItem(id: 'item-1', question: 'Вопрос 1', orderIndex: 0),
            TemplateItem(id: 'item-2', question: 'Вопрос 2', orderIndex: 1),
            TemplateItem(id: 'item-3', question: 'Вопрос 3', orderIndex: 2),
          ],
        ),
      ],
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.switchUser('user-a');
  });

  tearDown(() async {
    await db.close();
  });

  test('bootstrap сохраняет справочники, шаблоны, инспекцию и фото', () async {
    final mobileApi = _FakeMobileApi();
    mobileApi.bootstrapPayload = {
      'sync_version': '2026-12-02T00:00:00+00:00',
      'server_time': '2026-12-02T00:00:00+00:00',
      'organizations': [
        {'id': 'org-1', 'name': 'Организация', 'is_active': true}
      ],
      'enterprises': [
        {
          'id': 'ent-1',
          'name': 'Предприятие',
          'organization_id': 'org-1',
          'is_active': true,
        }
      ],
      'departments': [
        {
          'id': 'dep-1',
          'name': 'Цех',
          'enterprise_id': 'ent-1',
          'order_index': 1,
          'is_active': true,
        }
      ],
      'checklist_types': [
        {'id': 'ct-1', 'code': 'workspace', 'name': 'Рабочее место'}
      ],
      'templates': [
        {
          'id': 'tpl-1',
          'name': 'Рабочее место',
          'type_code': 'workspace',
          'version': 1,
          'is_active': true,
          'updated_at': '2026-12-01T00:00:00+00:00',
          'sections': [
            {
              'id': 'sec-1',
              'name': 'Раздел 1',
              'order_index': 1,
              'items': [
                {
                  'id': 'item-1',
                  'question': 'Вопрос 1',
                  'order_index': 0,
                  'flags': {'allow_na': true, 'photo_required_yes': true},
                  'normative_refs': [
                    {
                      'id': 'ref-1',
                      'normative_doc': 'ПОТ',
                      'normative_clause': '1.1',
                    }
                  ],
                  'time_estimate': {
                    'estimated_seconds': 15,
                    'weight': 1.0
                  },
                },
                {'id': 'item-2', 'question': 'Вопрос 2', 'order_index': 1},
                {'id': 'item-3', 'question': 'Вопрос 3', 'order_index': 2},
              ],
            }
          ],
        }
      ],
      'inspections': [
        {
          'id': 'ins-1',
          'inspection_no': 'INS-2026-0001',
          'enterprise_id': 'ent-1',
          'primary_inspector_id': 'user-a',
          'checklist_types': ['workspace'],
          'status': 'in_progress',
          'updated_at': '2026-12-02T00:00:00+00:00',
          'checklists': [
            {
              'id': 'cl-1',
              'inspection_id': 'ins-1',
              'checklist_id': 'tpl-1',
              'checklist_type_code': 'workspace',
              'checklist_name': 'Рабочее место',
              'status': 'in_progress',
              'answers': [
                {
                  'id': 'ans-1',
                  'inspection_checklist_id': 'cl-1',
                  'checklist_item_id': 'item-1',
                  'status': 'pass',
                  'updated_at': '2026-12-02T00:00:00+00:00',
                  'photos': [
                    {
                      'id': 'photo-1',
                      'answer_id': 'ans-1',
                      'file_url': 'photos/1.jpg',
                      'checksum': 'c1',
                      'updated_at': '2026-12-02T00:00:00+00:00',
                    }
                  ],
                },
                {
                  'id': 'ans-2',
                  'inspection_checklist_id': 'cl-1',
                  'checklist_item_id': 'item-2',
                  'status': 'pass',
                  'updated_at': '2026-12-02T00:00:00+00:00',
                  'photos': [
                    {
                      'id': 'photo-2',
                      'answer_id': 'ans-2',
                      'file_url': 'photos/2.jpg',
                      'updated_at': '2026-12-02T00:00:00+00:00',
                    }
                  ],
                },
                {
                  'id': 'ans-3',
                  'inspection_checklist_id': 'cl-1',
                  'checklist_item_id': 'item-3',
                  'status': 'pass',
                  'updated_at': '2026-12-02T00:00:00+00:00',
                },
              ],
            }
          ],
        }
      ],
      'photos': [
        {
          'id': 'photo-1',
          'answer_id': 'ans-1',
          'file_url': 'photos/1.jpg',
          'checksum': 'c1',
          'updated_at': '2026-12-02T00:00:00+00:00',
        },
        {
          'id': 'photo-2',
          'answer_id': 'ans-2',
          'file_url': 'photos/2.jpg',
          'updated_at': '2026-12-02T00:00:00+00:00',
        },
      ],
    };

    final repo = InspectionsRepository(api: _NoopInspectionsApi(), db: db);
    final sync = SyncService(
      db: db,
      inspections: repo,
      media: _FakeMediaRepository(),
      mobileApi: mobileApi,
    );
    final stages = <String>[];
    await sync.bootstrap(onProgress: (stage, progress) => stages.add(stage));

    expect(stages, isNotEmpty);
    expect(await db.isBootstrapped(), isTrue);
    final meta = await db.getSyncMeta();
    expect(meta!.lastServerVersion, '2026-12-02T00:00:00+00:00');

    expect(await db.allEnterprises(), hasLength(1));
    expect(await db.departmentsOf('ent-1'), hasLength(1));
    expect(await db.allChecklistTypes(), hasLength(1));
    final templates = await db.allTemplates();
    expect(templates, hasLength(1));
    expect(templates.single.sections.single.items, hasLength(3));

    final inspections = await db.allInspections();
    expect(inspections, hasLength(1));
    expect(inspections.single.inspectionNo, 'INS-2026-0001');

    final answer = await db.getAnswerByLocalId('cl-1:item-1');
    expect(answer, isNotNull);
    expect(answer!.serverAnswerId, 'ans-1');
    expect(answer.dirty, isFalse);

    final photos = await db.cachedPhotosForAnswer(answerId: 'ans-1');
    expect(photos, hasLength(1));
    expect(photos.single.serverPhotoId, 'photo-1');

    final questions = await db.getCachedQuestion('cl-1');
    expect(questions, isNotNull);
    expect(questions!.payloadJson, contains('Вопрос 1'));
    expect(await db.hasLocalData(), isTrue);

    // Сбой повторного bootstrap не должен терять сохранённые данные и маркер.
    mobileApi.bootstrapError = StateError('Нет соединения');
    await expectLater(
      sync.bootstrap(),
      throwsA(isA<StateError>()),
    );
    expect(await db.isBootstrapped(), isTrue);
    expect(await db.allTemplates(), hasLength(1));
    expect(await db.allInspections(), hasLength(1));
  });

  test('hasLocalData отличает пустую БД от локального кэша', () async {
    expect(await db.hasLocalData(), isFalse);

    await db.replaceTemplates([_template()]);

    expect(await db.hasLocalData(), isTrue);
  });

  test('AuthProvider пускает офлайн при локальных данных без маркера bootstrap',
      () async {
    await db.replaceTemplates([_template()]);
    FlutterSecureStorage.setMockInitialValues({});
    final storage = TokenStorage();
    await storage.load();
    await storage.saveTokens(
      accessToken: _jwt(DateTime.now().add(const Duration(hours: 1))),
      refreshToken: _jwt(DateTime.now().add(const Duration(days: 5))),
      user: User(
        id: 'user-a',
        email: 'user@test.com',
        fullName: 'Offline User',
      ).toJson(),
    );
    final client = ApiClient(tokenStorage: storage);
    final authRepo = AuthRepository(
      client: client,
      storage: storage,
      api: AuthApi(client),
      db: db,
    );
    final sync = SyncService(
      db: db,
      inspections: InspectionsRepository(api: _NoopInspectionsApi(), db: db),
      media: _FakeMediaRepository(),
      mobileApi: _FakeMobileApi(),
    );
    final provider = AuthProvider(authRepo, syncService: sync);

    await provider.bootstrap();

    expect(await db.isBootstrapped(), isFalse);
    expect(provider.user?.id, 'user-a');
    expect(provider.needsBootstrap, isFalse);
    expect(provider.canContinueOffline, isTrue);
  });

  test('AuthProvider требует bootstrap при пустой локальной БД', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final storage = TokenStorage();
    await storage.load();
    await storage.saveTokens(
      accessToken: _jwt(DateTime.now().add(const Duration(hours: 1))),
      refreshToken: _jwt(DateTime.now().add(const Duration(days: 5))),
      user: User(
        id: 'user-a',
        email: 'user@test.com',
        fullName: 'Offline User',
      ).toJson(),
    );
    final client = ApiClient(tokenStorage: storage);
    final authRepo = AuthRepository(
      client: client,
      storage: storage,
      api: AuthApi(client),
      db: db,
    );
    final mobileApi = _FakeMobileApi()
      ..bootstrapError = StateError('Нет соединения');
    final sync = SyncService(
      db: db,
      inspections: InspectionsRepository(api: _NoopInspectionsApi(), db: db),
      media: _FakeMediaRepository(),
      mobileApi: mobileApi,
    );
    final provider = AuthProvider(authRepo, syncService: sync);

    await provider.bootstrap();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(provider.user?.id, 'user-a');
    expect(provider.needsBootstrap, isTrue);
    expect(provider.canContinueOffline, isFalse);
    expect(provider.bootstrapError, isNotNull);
  });

  test('pull delta применяет изменения, удаления и не затирает dirty', () async {
    final mobileApi = _FakeMobileApi();
    mobileApi.bootstrapPayload = {
      'sync_version': '2026-12-02T00:00:00+00:00',
      'server_time': '2026-12-02T00:00:00+00:00',
      'organizations': [],
      'enterprises': [],
      'departments': [],
      'checklist_types': [],
      'templates': [
        {
          'id': 'tpl-1',
          'name': 'Рабочее место',
          'type_code': 'workspace',
          'version': 1,
          'is_active': true,
          'updated_at': '2026-12-01T00:00:00+00:00',
          'sections': [
            {
              'id': 'sec-1',
              'name': 'Раздел 1',
              'order_index': 1,
              'items': [
                {'id': 'item-1', 'question': 'Вопрос 1', 'order_index': 0},
                {'id': 'item-2', 'question': 'Вопрос 2', 'order_index': 1},
                {'id': 'item-3', 'question': 'Вопрос 3', 'order_index': 2},
              ],
            }
          ],
        }
      ],
      'inspections': [
        {
          'id': 'ins-1',
          'inspection_no': 'INS-1',
          'enterprise_id': 'ent-1',
          'primary_inspector_id': 'user-a',
          'checklist_types': ['workspace'],
          'status': 'in_progress',
          'updated_at': '2026-12-02T00:00:00+00:00',
          'checklists': [
            {
              'id': 'cl-1',
              'inspection_id': 'ins-1',
              'checklist_id': 'tpl-1',
              'checklist_type_code': 'workspace',
              'status': 'in_progress',
              'answers': [
                {
                  'id': 'ans-1',
                  'inspection_checklist_id': 'cl-1',
                  'checklist_item_id': 'item-1',
                  'status': 'pass',
                  'updated_at': '2026-12-02T00:00:00+00:00',
                  'photos': [
                    {
                      'id': 'photo-1',
                      'answer_id': 'ans-1',
                      'file_url': 'photos/1.jpg',
                    }
                  ],
                },
                {
                  'id': 'ans-2',
                  'inspection_checklist_id': 'cl-1',
                  'checklist_item_id': 'item-2',
                  'status': 'pass',
                  'updated_at': '2026-12-02T00:00:00+00:00',
                  'photos': [
                    {
                      'id': 'photo-2',
                      'answer_id': 'ans-2',
                      'file_url': 'photos/2.jpg',
                    }
                  ],
                },
                {
                  'id': 'ans-3',
                  'inspection_checklist_id': 'cl-1',
                  'checklist_item_id': 'item-3',
                  'status': 'pass',
                  'updated_at': '2026-12-02T00:00:00+00:00',
                },
              ],
            }
          ],
        }
      ],
      'photos': [],
    };

    final repo = InspectionsRepository(api: _NoopInspectionsApi(), db: db);
    final sync = SyncService(
      db: db,
      inspections: repo,
      media: _FakeMediaRepository(),
      mobileApi: mobileApi,
    );
    await sync.bootstrap();

    // Локальная неотправленная правка ответа item-1.
    await db.upsertLocalAnswer(
      localId: 'cl-1:item-1',
      inspectionChecklistId: 'cl-1',
      checklistItemId: 'item-1',
      status: 'fail',
      comment: 'локально',
      dirty: true,
    );

    mobileApi.syncPayload = {
      'sync_version': '2026-12-03T00:00:00+00:00',
      'server_time': '2026-12-03T00:00:00+00:00',
      'organizations': [],
      'enterprises': [],
      'departments': [],
      'checklist_types': [],
      'templates': [],
      'inspections': [
        {
          'id': 'ins-1',
          'inspection_no': 'INS-1',
          'enterprise_id': 'ent-1',
          'primary_inspector_id': 'user-a',
          'checklist_types': ['workspace'],
          'status': 'in_progress',
          'updated_at': '2026-12-03T00:00:00+00:00',
          'checklists': [
            {
              'id': 'cl-1',
              'inspection_id': 'ins-1',
              'checklist_id': 'tpl-1',
              'checklist_type_code': 'workspace',
              'status': 'in_progress',
              'answers': [
                {
                  'id': 'ans-1',
                  'inspection_checklist_id': 'cl-1',
                  'checklist_item_id': 'item-1',
                  'status': 'pass',
                  'updated_at': '2026-12-03T00:00:00+00:00',
                },
                {
                  'id': 'ans-3',
                  'inspection_checklist_id': 'cl-1',
                  'checklist_item_id': 'item-3',
                  'status': 'fail',
                  'comment': 'сервер',
                  'updated_at': '2026-12-03T00:00:00+00:00',
                },
              ],
            }
          ],
        }
      ],
      'photos': [],
      'deleted': {
        'templates': [],
        'inspections': [],
        'checklists': [],
        'answers': [
          {
            'id': 'ans-2',
            'inspection_checklist_id': 'cl-1',
            'checklist_item_id': 'item-2',
          }
        ],
        'photos': [
          {'id': 'photo-2', 'answer_id': 'ans-2'}
        ],
      },
    };

    await sync.pullDelta();

    expect(mobileApi.lastSince, '2026-12-02T00:00:00+00:00');

    final dirty = await db.getAnswerByLocalId('cl-1:item-1');
    expect(dirty!.dirty, isTrue);
    expect(dirty.status, 'fail');
    expect(dirty.comment, 'локально');

    final updated = await db.getAnswerByLocalId('cl-1:item-3');
    expect(updated!.status, 'fail');
    expect(updated.comment, 'сервер');
    expect(updated.serverUpdatedAt!.toUtc(), DateTime.utc(2026, 12, 3));

    expect(await db.getAnswerByLocalId('cl-1:item-2'), isNull);
    expect(await db.getCachedPhoto('photo-2'), isNull);
    expect(await db.getCachedPhoto('photo-1'), isNotNull);

    final meta = await db.getSyncMeta();
    expect(meta!.lastServerVersion, '2026-12-03T00:00:00+00:00');
  });

  test('офлайн-создание из локального шаблона и порядок push', () async {
    await db.replaceTemplates([_template()]);
    final repo = _RecordingInspectionsRepository(db);
    final sync = SyncService(
      db: db,
      inspections: repo,
      media: _FakeMediaRepository(),
    );

    final inspection = await repo.createInspection(
      enterpriseId: 'ent-1',
      checklistTypes: const ['workspace'],
      workplace: 'Цех',
    );
    expect(inspection.syncState, 'local');
    expect(inspection.checklistTypes, ['workspace']);
    final checklistId = inspection.checklists.single.id;
    final cached = await db.getInspection(inspection.id);
    expect(cached!.syncState, 'local');
    final questionPayload = await db.getCachedQuestion(checklistId);
    expect(questionPayload, isNotNull);
    expect(questionPayload!.payloadJson, contains('Вопрос 1'));

    // Создание сразу попало в локальную очередь синхронизации.
    final createQueue = await db.pendingQueueByType('inspection');
    expect(createQueue, hasLength(1));
    expect(createQueue.single.operation, 'create');
    expect(createQueue.single.entityId, '${inspection.id}:create');

    // Пользователь начал, ответил и завершил инспекцию офлайн.
    final now = DateTime.now();
    await db.updateInspectionStatusLocal(
      inspection.id,
      'in_progress',
      startedAt: now,
    );
    await sync.enqueueInspectionAction(inspection.id, 'start');
    await db.upsertLocalAnswer(
      localId: '$checklistId:item-1',
      inspectionChecklistId: checklistId,
      checklistItemId: 'item-1',
      status: 'pass',
      dirty: true,
    );
    await db.enqueueAnswerUpsert('$checklistId:item-1');

    final result = await sync.requestSync();
    expect(repo.calls, ['create', 'start', 'answer']);
    expect(result.processedActions, 2);
    expect(result.pushedAnswers, 1);
    expect(await db.hasPendingSyncRequest(), isFalse);

    final synced = await db.getInspection(inspection.id);
    expect(synced!.inspectionNo, 'INS-2026-0001');
    expect(synced.syncState, 'synced');
    expect(synced.status, 'in_progress');

    final answer = await db.getAnswerByLocalId('$checklistId:item-1');
    expect(answer!.dirty, isFalse);
    expect(answer.serverAnswerId, 'srv-answer-item-1');
  });

  test('офлайн-завершение сохраняет статус и синхронизируется после повтора',
      () async {
    await db.replaceTemplates([_template()]);
    final repo = _RecordingInspectionsRepository(db);
    final sync = SyncService(
      db: db,
      inspections: repo,
      media: _FakeMediaRepository(),
    );

    final inspection = await repo.createInspection(
      enterpriseId: 'ent-1',
      checklistTypes: const ['workspace'],
    );
    final now = DateTime.now();
    await db.updateInspectionStatusLocal(
      inspection.id,
      'in_progress',
      startedAt: now,
      syncState: 'local',
    );
    await sync.enqueueInspectionAction(inspection.id, 'start');
    await db.updateInspectionStatusLocal(
      inspection.id,
      'completed',
      completedAt: now,
      syncState: 'local',
    );
    await sync.enqueueInspectionAction(inspection.id, 'complete');

    repo.completeError = ApiException(
      'Не все пункты заполнены: осталось 1',
      statusCode: 409,
    );
    await sync.requestSync();

    var cached = await db.getInspection(inspection.id);
    expect(cached!.status, 'completed');
    expect(cached.syncState, 'local');
    expect(
      await db.inspectionActionError(inspection.id, 'complete'),
      'Не все пункты заполнены: осталось 1',
    );

    repo.completeError = null;
    await sync.onConnectivityRestored();

    cached = await db.getInspection(inspection.id);
    expect(cached!.status, 'completed');
    expect(cached.syncState, 'synced');
    expect(await db.inspectionActionError(inspection.id, 'complete'), isNull);
    expect(repo.calls, ['create', 'start', 'complete', 'complete']);
  });

  test('локальная проверка полноты ловит пункты, комментарии и фото',
      () async {
    await db.replaceTemplates([_template()]);
    final repo = InspectionsRepository(api: _NoopInspectionsApi(), db: db);
    final inspection = await repo.createInspection(
      enterpriseId: 'ent-1',
      checklistTypes: const ['workspace'],
    );
    final checklist = inspection.checklists.single;
    await db.updateInspectionStatusLocal(
      inspection.id,
      'in_progress',
      startedAt: DateTime.now(),
      syncState: 'local',
    );
    await db.upsertLocalAnswer(
      localId: '${checklist.id}:item-1',
      inspectionChecklistId: checklist.id,
      checklistItemId: 'item-1',
      status: 'pass',
      dirty: true,
    );

    var result = await repo.validateCompletion(inspection.id);
    expect(result.isComplete, isFalse);
    expect(result.missingAnswers, 2);
    expect(result.message, contains('Не все пункты заполнены: осталось 2'));
    expect(
      result.message,
      contains('Чек-лист «Рабочее место»: не заполнен пункт «Вопрос 2»'),
    );
    expect(
      result.message,
      contains('Чек-лист «Рабочее место»: не заполнен пункт «Вопрос 3»'),
    );

    await db.upsertLocalAnswer(
      localId: '${checklist.id}:item-2',
      inspectionChecklistId: checklist.id,
      checklistItemId: 'item-2',
      status: 'fail',
      dirty: true,
    );
    await db.upsertLocalAnswer(
      localId: '${checklist.id}:item-3',
      inspectionChecklistId: checklist.id,
      checklistItemId: 'item-3',
      status: 'pass',
      dirty: true,
    );
    result = await repo.validateCompletion(inspection.id);
    expect(result.missingAnswers, 0);
    expect(result.missingComments, 1);
    expect(result.message, contains('У 1 нарушений отсутствует комментарий'));
    expect(
      result.message,
      contains(
        'Чек-лист «Рабочее место»: у пункта «Вопрос 2» '
        'отсутствует комментарий к нарушению',
      ),
    );

    await db.upsertLocalAnswer(
      localId: '${checklist.id}:item-2',
      inspectionChecklistId: checklist.id,
      checklistItemId: 'item-2',
      status: 'fail',
      comment: 'Замечание',
      dirty: true,
    );
    result = await repo.validateCompletion(inspection.id);
    expect(result.isComplete, isTrue);

    final photoTemplate = ChecklistTemplate(
      id: 'tpl-photo',
      name: 'Фото-чек-лист',
      typeCode: 'workspace',
      version: 2,
      sections: [
        TemplateSection(
          id: 'sec-photo',
          name: 'Раздел',
          orderIndex: 1,
          items: [
            TemplateItem(
              id: 'item-photo',
              question: 'Нужно фото',
              orderIndex: 0,
              flags: ItemFlags(photoRequiredYes: true),
            ),
          ],
        ),
      ],
    );
    await db.replaceTemplates([photoTemplate]);
    final photoInspection = await repo.createInspection(
      enterpriseId: 'ent-1',
      checklistTypes: const ['workspace'],
    );
    final photoChecklist = photoInspection.checklists.single;
    final photoLocalAnswerId = '${photoChecklist.id}:item-photo';
    await db.upsertLocalAnswer(
      localId: photoLocalAnswerId,
      inspectionChecklistId: photoChecklist.id,
      checklistItemId: 'item-photo',
      status: 'pass',
      dirty: true,
    );

    result = await repo.validateCompletion(photoInspection.id);
    expect(result.missingPhotos, 1);
    expect(
      result.message,
      contains(
        'Чек-лист «Фото-чек-лист»: к пункту «Нужно фото» '
        'не приложено обязательное фото',
      ),
    );

    await db.insertLocalPhoto(
      localId: 'photo-local-1',
      answerLocalId: photoLocalAnswerId,
      localPath: '/tmp/photo.jpg',
    );
    result = await repo.validateCompletion(photoInspection.id);
    expect(result.isComplete, isTrue);
  });

  test('офлайн-создание без шаблона выбранного типа отклоняется', () async {
    final repo = InspectionsRepository(api: _NoopInspectionsApi(), db: db);
    await expectLater(
      repo.createInspection(
        enterpriseId: 'ent-1',
        checklistTypes: const ['repair'],
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('офлайн-создание без шаблона workspace отклоняется', () async {
    final repo = InspectionsRepository(api: _NoopInspectionsApi(), db: db);
    await expectLater(
      repo.createInspection(
        enterpriseId: 'ent-1',
        checklistTypes: const ['workspace'],
      ),
      throwsA(isA<StateError>()),
    );
    expect(await db.allInspections(), isEmpty);
    expect(await db.pendingQueueByType('inspection'), isEmpty);
  });

  test('справочники читаются из локального кэша без сети', () async {
    await db.upsertOrganizations(
      [Organization(id: 'org-1', name: 'Организация')],
    );
    await db.upsertEnterprises(
      [Enterprise(id: 'ent-1', name: 'Предприятие', organizationId: 'org-1')],
    );
    await db.upsertDepartments(
      [SubDepartment(id: 'dep-1', name: 'Цех', enterpriseId: 'ent-1')],
    );
    await db.upsertContractors(
      [ContractorOrganization(id: 'con-1', name: 'Подрядчик')],
    );
    await db.upsertChecklistTypes(
      [ChecklistType(id: 'ct-1', code: 'workspace', name: 'Рабочее место')],
    );

    final orgApi = _FailingOrganizationsApi();
    final typesApi = _FailingChecklistTypesApi();
    final orgRepo = OrganizationsRepository(
      api: orgApi,
      checklistTypesApi: typesApi,
      db: db,
    );

    expect(
      await orgRepo.getOrganizations(forceRefresh: true, allowNetwork: false),
      hasLength(1),
    );
    expect(
      await orgRepo.getEnterprises(forceRefresh: true, allowNetwork: false),
      hasLength(1),
    );
    expect(
      await orgRepo.getDepartments(
        'ent-1',
        forceRefresh: true,
        allowNetwork: false,
      ),
      hasLength(1),
    );
    expect(
      await orgRepo.getContractors(forceRefresh: true, allowNetwork: false),
      hasLength(1),
    );
    expect(
      await orgRepo.getChecklistTypes(forceRefresh: true, allowNetwork: false),
      hasLength(1),
    );
    expect(orgApi.calls, 0);
    expect(typesApi.calls, 0);

    // forceRefresh при сетевой ошибке возвращает кэш без исключения.
    expect(await orgRepo.getContractors(forceRefresh: true), hasLength(1));
    expect(orgApi.calls, 1);
  });

  test('подрядная организация создаётся офлайн и ставится в очередь',
      () async {
    final orgApi = _FailingOrganizationsApi();
    final orgRepo = OrganizationsRepository(
      api: orgApi,
      checklistTypesApi: _FailingChecklistTypesApi(),
      db: db,
    );

    final created = await orgRepo.createContractor(
      name: '  ООО Подрядчик  ',
      address: 'ул. Строителей, 1',
      inn: '7701234567',
      responsiblePerson: 'Иванов И.И.',
      phone: '+7 900 000-00-00',
      email: 'contractor@test.com',
    );

    expect(created.id, startsWith('local-contractor-'));
    expect(created.name, 'ООО Подрядчик');
    expect(orgApi.calls, 0);

    final cached = await db.allContractors();
    expect(cached, hasLength(1));
    expect(cached.single.id, created.id);

    final queue = await db.pendingQueueByType('contractor');
    expect(queue, hasLength(1));
    expect(queue.single.operation, 'create');
    expect(queue.single.entityId, created.id);
    final payload = jsonDecode(queue.single.payloadJson) as Map;
    expect(payload['local_id'], created.id);
    expect(payload['name'], 'ООО Подрядчик');
    expect(payload['address'], 'ул. Строителей, 1');
    expect(payload['inn'], '7701234567');
    expect(payload['responsible_person'], 'Иванов И.И.');
    expect(payload['phone'], '+7 900 000-00-00');
    expect(payload['email'], 'contractor@test.com');
  });

  test('sync создаёт подрядчика и переназначает ID в инспекции', () async {
    await db.replaceTemplates([_template()]);
    final api = _RecordingOrganizationsApi();
    final orgRepo = OrganizationsRepository(
      api: api,
      checklistTypesApi: _FailingChecklistTypesApi(),
      db: db,
    );
    final contractor = await orgRepo.createContractor(
      name: 'ООО Подрядчик',
      address: 'ул. Строителей, 1',
      inn: '7701234567',
      responsiblePerson: 'Иванов И.И.',
      phone: '+7 900 000-00-00',
      email: 'contractor@test.com',
    );
    final inspectionsRepo = _RecordingInspectionsRepository(db);
    final inspection = await inspectionsRepo.createInspection(
      enterpriseId: 'ent-1',
      contractorOrganizationId: contractor.id,
      contractorOrganizationName: contractor.name,
      checklistTypes: const ['workspace'],
    );
    final sync = SyncService(
      db: db,
      inspections: inspectionsRepo,
      media: _FakeMediaRepository(),
      organizations: orgRepo,
    );

    final result = await sync.runOnce();

    expect(result.processedActions, greaterThanOrEqualTo(2));
    expect(api.createdPayloads, hasLength(1));
    expect(api.createdPayloads.single['name'], 'ООО Подрядчик');
    expect(api.createdPayloads.single['inn'], '7701234567');
    final contractors = await db.allContractors();
    expect(contractors.map((c) => c.id), ['srv-contractor-1']);
    expect(await db.lookupServerId(contractor.id), 'srv-contractor-1');
    expect(
      inspectionsRepo.createdContractorIds.last,
      'srv-contractor-1',
    );
    final synced = await db.getInspection(inspection.id);
    expect(synced!.contractorOrganizationId, 'srv-contractor-1');
    expect(await db.pendingQueueByType('contractor'), isEmpty);
  });

  test('офлайн: создание инспекции, старт и заполнение чек-листа без сети',
      () async {
    await db.replaceTemplates([_template()]);
    final repo = _FailingInspectionsRepository(db);
    final sync = SyncService(
      db: db,
      inspections: repo,
      media: _FakeMediaRepository(),
    );

    final inspection = await repo.createInspection(
      enterpriseId: 'ent-1',
      checklistTypes: const ['workspace'],
      workplace: 'Цех',
    );
    final checklistId = inspection.checklists.single.id;

    final questions = await repo.getLocalQuestions(
      inspection.id,
      checklistId,
    );
    expect(questions, isNotNull);
    expect(questions!.sections.single.questions, hasLength(3));

    await db.updateInspectionStatusLocal(
      inspection.id,
      'in_progress',
      startedAt: DateTime.now(),
    );
    await sync.enqueueInspectionAction(inspection.id, 'start');

    final localId1 = '$checklistId:item-1';
    await db.upsertLocalAnswer(
      localId: localId1,
      inspectionChecklistId: checklistId,
      checklistItemId: 'item-1',
      status: 'fail',
      comment: 'офлайн',
      dirty: true,
    );
    await db.enqueueAnswerUpsert(localId1);
    final localId2 = '$checklistId:item-2';
    await db.upsertLocalAnswer(
      localId: localId2,
      inspectionChecklistId: checklistId,
      checklistItemId: 'item-2',
      status: 'pass',
      dirty: true,
    );
    await db.enqueueAnswerUpsert(localId2);

    final result = await sync.requestSync();

    expect(repo.networkCalls, 4);
    expect(result.failedAnswers, 4);
    // Локальные данные и очередь сохранены, несмотря на сетевые ошибки.
    final localInspection = await db.getInspection(inspection.id);
    expect(localInspection!.status, 'in_progress');
    expect(localInspection.syncState, 'local');
    final saved = await db.answersOfChecklist(checklistId);
    expect(saved, hasLength(2));
    expect(
      saved.firstWhere((a) => a.checklistItemId == 'item-1').comment,
      'офлайн',
    );
    expect(saved.every((a) => a.dirty), isTrue);
    expect(await db.pendingQueueByType('answer'), hasLength(2));
    expect(await db.pendingQueueByType('inspection'), isNotEmpty);
  });

  test('PhotoCacheService скачивает фото и сохраняет локальный путь', () async {
    final tempDir = await Directory.systemTemp.createTemp('inspectra_photos');
    addTearDown(() async {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    await db.upsertCachedPhoto(
      serverPhotoId: 'photo-1',
      answerId: 'ans-1',
      mimeType: 'image/jpeg',
    );
    final media = _FakeMediaRepository();
    final cache = PhotoCacheService(
      media: media,
      db: db,
      directoryProvider: () async => tempDir,
    );
    final downloaded = await cache.downloadMissing();
    expect(downloaded, 1);
    final photo = await db.getCachedPhoto('photo-1');
    expect(photo!.localPath, isNotNull);
    expect(File(photo.localPath!).existsSync(), isTrue);
    expect(File(photo.localPath!).readAsBytesSync(), [1, 2, 3]);

    // Повторный вызов не перекачивает уже сохранённое фото.
    expect(await cache.downloadMissing(), 0);

    await db.deleteCachedPhoto('photo-1');
    expect(File(photo.localPath!).existsSync(), isFalse);
  });

  test('PhotoCacheService сообщает об ошибках и повторяет недокачанные фото',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('inspectra_photos');
    addTearDown(() async {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    await db.upsertCachedPhoto(
      serverPhotoId: 'photo-ok',
      answerId: 'ans-1',
      mimeType: 'image/jpeg',
    );
    await db.upsertCachedPhoto(
      serverPhotoId: 'photo-fail',
      answerId: 'ans-1',
      mimeType: 'image/jpeg',
    );
    final media = _FakeMediaRepository();
    media.downloadErrors['photo-fail'] =
        ApiException('Нет соединения', isNetworkError: true);
    final cache = PhotoCacheService(
      media: media,
      db: db,
      directoryProvider: () async => tempDir,
    );

    final reports = <String, Object>{};
    final result = await cache.downloadMissingWithReport(
      onPhotoError: (id, error) => reports[id] = error,
    );

    expect(result.total, 2);
    expect(result.downloaded, 1);
    expect(result.failed, 1);
    expect(result.errors.containsKey('photo-fail'), isTrue);
    expect(reports.containsKey('photo-fail'), isTrue);
    expect(cache.errorFor('photo-fail'), isNotNull);

    final ok = await db.getCachedPhoto('photo-ok');
    expect(ok!.localPath, isNotNull);
    expect(File(ok.localPath!).existsSync(), isTrue);
    final failed = await db.getCachedPhoto('photo-fail');
    expect(failed!.localPath, isNull);

    // Успешная повторная попытка очищает ошибку и сохраняет файл.
    media.downloadErrors.clear();
    final retry = await cache.downloadMissingWithReport();
    expect(retry.downloaded, 1);
    expect(retry.failed, 0);
    expect(cache.errorFor('photo-fail'), isNull);
    final retried = await db.getCachedPhoto('photo-fail');
    expect(retried!.localPath, isNotNull);
    expect(File(retried.localPath!).existsSync(), isTrue);
  });

  test('удаление серверного фото не удаляет локальный файл до синхронизации',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('inspectra_photos');
    addTearDown(() async {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    await db.upsertCachedPhoto(
      serverPhotoId: 'photo-1',
      answerId: 'ans-1',
      mimeType: 'image/jpeg',
    );
    final cache = PhotoCacheService(
      media: _FakeMediaRepository(),
      db: db,
      directoryProvider: () async => tempDir,
    );
    await cache.downloadMissing();
    final cached = await db.getCachedPhoto('photo-1');
    final path = cached!.localPath!;
    expect(File(path).existsSync(), isTrue);

    await db.enqueuePhotoDelete('photo-1');
    await db.markCachedPhotoDeleted('photo-1');

    expect(await db.cachedPhotosForAnswer(answerId: 'ans-1'), isEmpty);
    expect(await db.allCachedPhotos(), isEmpty);
    expect((await db.getCachedPhoto('photo-1'))!.isDeleted, isTrue);
    expect(File(path).existsSync(), isTrue);

    // Физическое удаление происходит после подтверждения сервером.
    await db.deleteCachedPhoto('photo-1');
    expect(File(path).existsSync(), isFalse);
    expect(await db.getCachedPhoto('photo-1'), isNull);
  });

  test('bootstrap ставит маркер завершения только после загрузки фото',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('inspectra_photos');
    addTearDown(() async {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final mobileApi = _FakeMobileApi()
      ..bootstrapPayload = {
        'sync_version': '2026-12-02T00:00:00+00:00',
        'server_time': '2026-12-02T00:00:00+00:00',
        'organizations': [],
        'enterprises': [],
        'departments': [],
        'contractors': [],
        'checklist_types': [],
        'templates': [],
        'inspections': [],
        'photos': [
          {'id': 'photo-1', 'answer_id': 'ans-1', 'mime_type': 'image/jpeg'},
          {'id': 'photo-2', 'answer_id': 'ans-2', 'mime_type': 'image/jpeg'},
        ],
      };
    final media = _FakeMediaRepository();
    media.downloadErrors['photo-2'] =
        ApiException('Нет соединения', isNetworkError: true);
    final cache = PhotoCacheService(
      media: media,
      db: db,
      directoryProvider: () async => tempDir,
    );
    final sync = SyncService(
      db: db,
      inspections: InspectionsRepository(api: _NoopInspectionsApi(), db: db),
      media: media,
      mobileApi: mobileApi,
      photoCache: cache,
    );

    await sync.bootstrap();

    // Данные и версия синхронизации сохранены, но маркер не выставлен,
    // пока не скачаны все фото.
    var meta = await db.getSyncMeta();
    expect(meta, isNotNull);
    expect(meta!.lastServerVersion, '2026-12-02T00:00:00+00:00');
    expect(meta.bootstrapCompletedAt, isNull);
    expect(await db.isBootstrapped(), isFalse);
    expect(sync.lastError, contains('Не удалось загрузить фото'));
    expect(await db.allCachedPhotos(), hasLength(2));

    // Повторный bootstrap докачивает фото и только тогда ставит маркер.
    media.downloadErrors.clear();
    await sync.bootstrap();

    meta = await db.getSyncMeta();
    expect(meta!.bootstrapCompletedAt, isNotNull);
    expect(await db.isBootstrapped(), isTrue);
    expect(sync.lastError, isNull);
    final second = await db.getCachedPhoto('photo-2');
    expect(second!.localPath, isNotNull);
    expect(File(second.localPath!).existsSync(), isTrue);
  });

  test('откат транзакции не удаляет файлы кэша фото', () async {
    final tempDir = await Directory.systemTemp.createTemp('inspectra_photos');
    addTearDown(() async {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    await db.upsertCachedPhoto(
      serverPhotoId: 'photo-1',
      answerId: 'ans-1',
      mimeType: 'image/jpeg',
    );
    final cache = PhotoCacheService(
      media: _FakeMediaRepository(),
      db: db,
      directoryProvider: () async => tempDir,
    );
    await cache.downloadMissing();
    final path = (await db.getCachedPhoto('photo-1'))!.localPath!;
    expect(File(path).existsSync(), isTrue);

    await expectLater(
      db.transactionWithDeferredDeletes(() async {
        await db.deleteCachedPhoto('photo-1');
        throw StateError('сбой транзакции');
      }),
      throwsA(isA<StateError>()),
    );
    expect(await db.getCachedPhoto('photo-1'), isNotNull);
    expect(File(path).existsSync(), isTrue);

    await db.transactionWithDeferredDeletes(() async {
      await db.deleteCachedPhoto('photo-1');
    });
    expect(await db.getCachedPhoto('photo-1'), isNull);
    expect(File(path).existsSync(), isFalse);
  });
}
