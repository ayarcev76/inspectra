import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/auth/token_storage.dart';
import 'package:inspectra_mobile/core/network/api_client.dart';
import 'package:inspectra_mobile/data/local/app_database.dart';
import 'package:inspectra_mobile/data/models/answer.dart';
import 'package:inspectra_mobile/data/models/inspection.dart';
import 'package:inspectra_mobile/data/models/photo.dart';
import 'package:inspectra_mobile/data/models/template.dart';
import 'package:inspectra_mobile/data/remote/inspections_api.dart';
import 'package:inspectra_mobile/data/remote/media_api.dart';
import 'package:inspectra_mobile/data/remote/mobile_api.dart';
import 'package:inspectra_mobile/data/repositories/inspections_repository.dart';
import 'package:inspectra_mobile/data/repositories/media_repository.dart';
import 'package:inspectra_mobile/features/photos/photo_cache_service.dart';
import 'package:inspectra_mobile/features/sync/sync_service.dart';

class _NoopInspectionsApi extends InspectionsApi {
  _NoopInspectionsApi() : super(ApiClient(tokenStorage: TokenStorage()));
}

class _NoopMediaApi extends MediaApi {
  _NoopMediaApi() : super(ApiClient(tokenStorage: TokenStorage()));
}

class _FakeMobileApi extends MobileApi {
  _FakeMobileApi() : super(ApiClient(tokenStorage: TokenStorage()));

  Map<String, dynamic>? bootstrapPayload;
  Map<String, dynamic>? syncPayload;
  String? lastSince;
  String? lastInspectionId;

  @override
  Future<Map<String, dynamic>> bootstrap() async => bootstrapPayload!;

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
  int uploads = 0;

  @override
  Future<List<int>> download(String photoId) async => bytes;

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
  final List<List<Map<String, dynamic>>> savedPayloads = [];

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
    final checklists = await _dbRef.checklistsOf(clientUuid);
    return Inspection(
      id: clientUuid,
      inspectionNo: 'INS-2026-0001',
      enterpriseId: enterpriseId,
      departmentId: departmentId,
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
    return Inspection(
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
  }

  @override
  Future<Inspection> completeInspection(String id) async {
    calls.add('complete');
    final cached = await _dbRef.getInspection(id);
    final checklists = await _dbRef.checklistsOf(id);
    return Inspection(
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
}
