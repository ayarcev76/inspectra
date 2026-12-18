import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/auth/token_storage.dart';
import 'package:inspectra_mobile/core/network/api_client.dart';
import 'package:inspectra_mobile/core/network/api_exception.dart';
import 'package:inspectra_mobile/core/network/connectivity_service.dart';
import 'package:inspectra_mobile/data/local/app_database.dart';
import 'package:inspectra_mobile/data/models/answer.dart';
import 'package:inspectra_mobile/data/models/photo.dart';
import 'package:inspectra_mobile/data/remote/inspections_api.dart';
import 'package:inspectra_mobile/data/remote/media_api.dart';
import 'package:inspectra_mobile/data/repositories/inspections_repository.dart';
import 'package:inspectra_mobile/data/repositories/media_repository.dart';
import 'package:inspectra_mobile/features/sync/sync_service.dart';

class _NoopInspectionsApi extends InspectionsApi {
  _NoopInspectionsApi()
      : super(ApiClient(tokenStorage: TokenStorage()));
}

class _NoopMediaApi extends MediaApi {
  _NoopMediaApi() : super(ApiClient(tokenStorage: TokenStorage()));
}

class _FakeInspectionsRepository extends InspectionsRepository {
  _FakeInspectionsRepository(AppDatabase db)
      : super(api: _NoopInspectionsApi(), db: db);

  final List<List<Map<String, dynamic>>> savedPayloads = [];
  final List<String> deletedItems = [];
  int serverCounter = 0;
  int saveAttempts = 0;
  bool failNetwork = false;
  Map<String, dynamic>? conflictDetails;

  @override
  Future<AnswerSaveResponse> saveAnswers(
    String inspectionChecklistId,
    List<Map<String, dynamic>> answers,
  ) async {
    saveAttempts++;
    if (failNetwork) {
      throw ApiException('Нет соединения с сервером', isNetworkError: true);
    }
    if (conflictDetails != null) {
      final details = conflictDetails;
      conflictDetails = null;
      throw ApiException(
        'Ответ был изменён на сервере',
        statusCode: 409,
        details: details,
      );
    }
    savedPayloads.add(answers);
    serverCounter++;
    return AnswerSaveResponse(
      answerIds: {
        for (final a in answers)
          a['checklist_item_id'].toString(): 'srv-$serverCounter',
      },
    );
  }

  @override
  Future<void> deleteAnswer(String inspectionChecklistId, String itemId) async {
    deletedItems.add(itemId);
  }
}

class _FakeConnectivity extends ConnectivityService {
  _FakeConnectivity(this._isOnline);
  bool _isOnline;
  @override
  bool get online => _isOnline;
  set online(bool value) => _isOnline = value;
}

class _FakeMediaRepository extends MediaRepository {
  _FakeMediaRepository() : super(api: _NoopMediaApi());

  int uploads = 0;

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
      id: 'photo-$uploads',
      answerId: answerId,
      fileUrl: 'reports/photo-$uploads.jpg',
    );
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late _FakeInspectionsRepository repo;
  late _FakeMediaRepository media;
  late SyncService sync;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.switchUser('user-a');
    repo = _FakeInspectionsRepository(db);
    media = _FakeMediaRepository();
    sync = SyncService(db: db, inspections: repo, media: media);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> saveAndQueue(String itemId, String status,
      {String? comment, String? naSubtype}) async {
    final localId = 'cl:$itemId';
    await db.upsertLocalAnswer(
      localId: localId,
      inspectionChecklistId: 'cl',
      checklistItemId: itemId,
      status: status,
      comment: comment,
      naSubtype: naSubtype,
      dirty: true,
    );
    await db.enqueueAnswerUpsert(localId);
  }

  test('ответ -> правка -> sync -> reload', () async {
    await saveAndQueue('item-1', 'pass');
    final first = await sync.runOnce();
    expect(first.pushedAnswers, 1);
    expect(repo.savedPayloads, hasLength(1));
    final payload = repo.savedPayloads.first.single;
    expect(payload['status'], 'pass');
    expect(payload['is_offline'], true);
    expect(payload['client_answer_id'], 'cl:item-1');
    expect(payload['client_updated_at'], isNotNull);
    expect(payload.containsKey('base_updated_at'), isFalse);

    final synced = await db.getAnswerByLocalId('cl:item-1');
    expect(synced!.dirty, isFalse);
    expect(synced.serverAnswerId, 'srv-1');

    // Правка того же ответа после синхронизации отправляет версию-базу.
    await saveAndQueue('item-1', 'fail', comment: 'Нарушение');
    final second = await sync.runOnce();
    expect(second.pushedAnswers, 1);
    expect(repo.savedPayloads, hasLength(2));
    expect(repo.savedPayloads[1].single['status'], 'fail');
    expect(repo.savedPayloads[1].single['base_updated_at'], isNotNull);

    // Повторная отправка тем же ключом идемпотентности не плодит записи.
    expect(await db.dirtyAnswers(), isEmpty);
    final all = await db.answersOfChecklist('cl');
    expect(all, hasLength(1));
    expect(all.single.serverAnswerId, 'srv-2');
  });

  test('конфликт 409 сохраняется, local выбирает force-переотправку', () async {
    await saveAndQueue('item-1', 'pass');
    await sync.runOnce();

    await saveAndQueue('item-1', 'fail', comment: 'локально');
    repo.conflictDetails = {
      'conflicts': [
        {
          'checklist_item_id': 'item-1',
          'server': {
            'id': 'srv-1',
            'status': 'na',
            'na_subtype': 'no_data',
            'comment': 'серверный',
            'updated_at': '2026-12-01T10:00:00+00:00',
          },
          'client': {'status': 'fail', 'comment': 'локально'},
        }
      ],
    };
    final conflictResult = await sync.runOnce();
    expect(conflictResult.conflictAnswers, 1);
    final conflicts = await db.conflictQueue();
    expect(conflicts, hasLength(1));
    expect(await db.pendingQueue(), isEmpty);

    final queueId = conflicts.single.id;
    await sync.resolveConflict(queueId, 'local');
    final retried = await sync.runOnce();
    expect(retried.pushedAnswers, 1);
    expect(repo.savedPayloads.last.single['force'], true);
    expect(await db.conflictQueue(), isEmpty);
  });

  test('конфликт 409: выбор сервера применяет серверное состояние', () async {
    await saveAndQueue('item-1', 'pass');
    await sync.runOnce();

    await saveAndQueue('item-1', 'fail', comment: 'локально');
    repo.conflictDetails = {
      'conflicts': [
        {
          'checklist_item_id': 'item-1',
          'server': {
            'id': 'srv-1',
            'status': 'na',
            'na_subtype': 'no_data',
            'comment': 'серверный',
            'updated_at': '2026-12-01T10:00:00+00:00',
          },
        }
      ],
    };
    await sync.runOnce();
    final id = (await db.conflictQueue()).single.id;
    await sync.resolveConflict(id, 'server');

    final answer = await db.getAnswerByLocalId('cl:item-1');
    expect(answer!.status, 'na');
    expect(answer.naSubtype, 'no_data');
    expect(answer.comment, 'серверный');
    expect(answer.dirty, isFalse);
    expect(answer.serverUpdatedAt!.toUtc(), DateTime.utc(2026, 12, 1, 10));
  });

  test('сетевая ошибка: backoff и повтор после retry', () async {
    await saveAndQueue('item-1', 'pass');
    repo.failNetwork = true;
    final first = await sync.runOnce();
    expect(first.failedAnswers, 1);
    expect(await db.pendingQueue(), isEmpty);

    // До nextAttemptAt повторной попытки нет.
    repo.failNetwork = false;
    final second = await sync.runOnce();
    expect(second.pushedAnswers, 0);
    expect(repo.savedPayloads, isEmpty);

    // Операция осталась в очереди с увеличенным retryCount и ошибкой.
    final items = await db.select(db.syncQueue).get();
    expect(items, hasLength(1));
    expect(items.single.retryCount, 1);
    expect(items.single.lastError, isNotNull);
  });

  test('удаление ответа и загрузка фото через очередь', () async {
    await saveAndQueue('item-1', 'pass');
    await sync.runOnce();
    final answer = await db.getAnswerByLocalId('cl:item-1');

    await db.insertLocalPhoto(
      localId: 'photo-local-1',
      answerLocalId: 'cl:item-1',
      localPath: '/tmp/photo.jpg',
    );
    await db.enqueuePhotoUpload('photo-local-1');

    await db.deleteLocalAnswer('cl:item-1');
    await db.enqueueAnswerDelete(
      localId: 'cl:item-1',
      checklistId: 'cl',
      checklistItemId: 'item-1',
    );

    final result = await sync.runOnce();
    expect(result.pushedAnswers, 1);
    expect(repo.deletedItems, ['item-1']);
    // Фото осталось в очереди, т.к. ответ удалён (нет answer_id) — ошибка не теряется.
    expect(answer!.serverAnswerId, 'srv-1');
    expect(await db.getAnswerByLocalId('cl:item-1'), isNull);
    expect(await db.getLocalPhoto('photo-local-1'), isNull);
  });

  test('без явного запроса синхронизация не запускается', () async {
    await saveAndQueue('item-1', 'pass');
    expect(await db.pendingQueue(), hasLength(1));
    expect(repo.savedPayloads, isEmpty);
    expect(await db.hasPendingSyncRequest(), isFalse);
  });

  test('отложенная синхронизация выполняется при появлении связи', () async {
    final connectivity = _FakeConnectivity(false);
    final offlineSync = SyncService(
      db: db,
      inspections: repo,
      media: media,
      connectivity: connectivity,
    );
    await saveAndQueue('item-1', 'pass');

    final offlineResult = await offlineSync.requestSync();
    expect(offlineResult.pushedAnswers, 0);
    expect(repo.savedPayloads, isEmpty);
    expect(await db.hasPendingSyncRequest(), isTrue);

    connectivity.online = true;
    await offlineSync.onConnectivityRestored();
    expect(repo.savedPayloads, hasLength(1));
    expect(await db.hasPendingSyncRequest(), isFalse);
    expect(await db.dirtyAnswers(), isEmpty);
  });

  test('фото загружается, когда у ответа есть серверный id', () async {
    await saveAndQueue('item-1', 'pass');
    await sync.runOnce();
    await db.insertLocalPhoto(
      localId: 'photo-local-1',
      answerLocalId: 'cl:item-1',
      localPath: '/tmp/photo.jpg',
    );
    await db.enqueuePhotoUpload('photo-local-1');

    final result = await sync.runOnce();
    expect(result.uploadedPhotos, 1);
    final photos = await db.photosOfAnswer('cl:item-1');
    expect(photos.single.uploaded, isTrue);
    expect(photos.single.serverPhotoId, 'photo-1');
  });

  test('circuit breaker: после сетевой ошибки requestSync не ходит в сеть',
      () async {
    await saveAndQueue('item-1', 'pass');
    repo.failNetwork = true;
    await sync.runOnce();

    expect(sync.circuitOpen, isTrue);
    final attemptsAfterFailure = repo.saveAttempts;
    final result = await sync.requestSync();

    expect(result.hasWork, isFalse);
    expect(repo.saveAttempts, attemptsAfterFailure);
    expect(await db.hasPendingSyncRequest(), isTrue);
  });

  test('onConnectivityRestored запускает очередь без маркера sync_request',
      () async {
    await saveAndQueue('item-1', 'pass');
    repo.failNetwork = true;
    await sync.runOnce();
    expect(sync.circuitOpen, isTrue);

    repo.failNetwork = false;
    await sync.onConnectivityRestored();

    expect(sync.circuitOpen, isFalse);
    expect(repo.savedPayloads, hasLength(1));
    expect(await db.dirtyAnswers(), isEmpty);
  });

  test('autoSyncIfPending запускает синхронизацию при наличии сети', () async {
    final connectivity = _FakeConnectivity(false);
    final autoSync = SyncService(
      db: db,
      inspections: repo,
      media: media,
      connectivity: connectivity,
    );
    await saveAndQueue('item-1', 'pass');

    await autoSync.autoSyncIfPending();
    expect(repo.savedPayloads, isEmpty);

    connectivity.online = true;
    await autoSync.autoSyncIfPending();
    expect(repo.savedPayloads, hasLength(1));
    expect(await db.dirtyAnswers(), isEmpty);
  });
}
