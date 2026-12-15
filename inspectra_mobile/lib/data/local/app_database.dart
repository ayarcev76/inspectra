import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/checklist_type.dart';
import '../models/inspection.dart';
import '../models/organization.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Локальная база данных (офлайн-первый режим): кэш справочников,
/// локальные ответы/фото и очередь синхронизации.
///
/// Все пользовательские данные (инспекции, чек-листы, вопросы, ответы, фото,
/// очередь) помечены `userId` текущего пользователя. При смене пользователя и
/// выходе данные предыдущего пользователя очищаются ([switchUser],
/// [clearUserData]).
@DriftDatabase(
  tables: [
    CachedOrganizations,
    CachedEnterprises,
    CachedDepartments,
    CachedChecklistTypes,
    CachedInspections,
    CachedChecklists,
    CachedQuestions,
    LocalAnswers,
    LocalPhotos,
    SyncQueue,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Конструктор для тестов (in-memory executor).
  AppDatabase.forTesting(super.executor);

  /// ID текущего пользователя ('' — данные не привязаны к пользователю).
  String currentUserId = '';

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(cachedInspections, cachedInspections.userId);
            await m.addColumn(cachedChecklists, cachedChecklists.userId);
            await m.addColumn(cachedQuestions, cachedQuestions.userId);
            await m.addColumn(localAnswers, localAnswers.userId);
            await m.addColumn(localAnswers, localAnswers.serverUpdatedAt);
            await m.addColumn(localPhotos, localPhotos.userId);
            await m.addColumn(syncQueue, syncQueue.userId);
          }
        },
      );

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'inspectra.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }

  /// Переключиться на другого пользователя, очистив данные предыдущего.
  Future<void> switchUser(String userId) async {
    if (currentUserId.isNotEmpty && currentUserId != userId) {
      await clearUserData(currentUserId);
    }
    currentUserId = userId;
  }

  /// Удалить все локальные данные пользователя (БД и файлы фото).
  Future<void> clearUserData(String userId) async {
    final photos = await (select(localPhotos)
          ..where((t) => t.userId.equals(userId)))
        .get();
    for (final photo in photos) {
      try {
        final file = File(photo.localPath);
        if (file.existsSync()) file.deleteSync();
      } catch (_) {
        // Файл мог быть уже удалён.
      }
    }
    await transaction(() async {
      await (delete(localPhotos)..where((t) => t.userId.equals(userId))).go();
      await (delete(localAnswers)..where((t) => t.userId.equals(userId))).go();
      await (delete(syncQueue)..where((t) => t.userId.equals(userId))).go();
      await (delete(cachedQuestions)..where((t) => t.userId.equals(userId)))
          .go();
      await (delete(cachedChecklists)..where((t) => t.userId.equals(userId)))
          .go();
      await (delete(cachedInspections)..where((t) => t.userId.equals(userId)))
          .go();
    });
    if (currentUserId == userId) currentUserId = '';
  }

  Future<void> clearCurrentUser() async {
    if (currentUserId.isNotEmpty) {
      await clearUserData(currentUserId);
    }
    currentUserId = '';
  }

  // ── Справочники ────────────────────────────────────────────────────

  Future<void> upsertOrganizations(List<Organization> items) async {
    final now = DateTime.now();
    await batch((b) {
      for (final o in items) {
        b.insert(
          cachedOrganizations,
          CachedOrganizationsCompanion.insert(
            id: o.id,
            name: o.name,
            isActive: Value(o.isActive),
            updatedAt: now,
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  Future<void> upsertEnterprises(List<Enterprise> items) async {
    final now = DateTime.now();
    await batch((b) {
      for (final e in items) {
        b.insert(
          cachedEnterprises,
          CachedEnterprisesCompanion.insert(
            id: e.id,
            name: e.name,
            address: Value(e.address),
            organizationId: Value(e.organizationId),
            isActive: Value(e.isActive),
            updatedAt: now,
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  Future<void> upsertDepartments(List<SubDepartment> items) async {
    final now = DateTime.now();
    await batch((b) {
      for (final d in items) {
        b.insert(
          cachedDepartments,
          CachedDepartmentsCompanion.insert(
            id: d.id,
            name: d.name,
            enterpriseId: d.enterpriseId,
            parentId: Value(d.parentId),
            orderIndex: Value(d.orderIndex),
            isActive: Value(d.isActive),
            updatedAt: now,
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  Future<void> upsertChecklistTypes(List<ChecklistType> items) async {
    final now = DateTime.now();
    await batch((b) {
      for (final t in items) {
        b.insert(
          cachedChecklistTypes,
          CachedChecklistTypesCompanion.insert(
            id: t.id,
            code: t.code,
            name: t.name,
            description: Value(t.description),
            isActive: Value(t.isActive),
            updatedAt: now,
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  Future<List<CachedEnterprise>> allEnterprises() =>
      (select(cachedEnterprises)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<List<CachedDepartment>> departmentsOf(String enterpriseId) =>
      (select(cachedDepartments)
            ..where((t) => t.enterpriseId.equals(enterpriseId))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .get();

  Future<List<CachedChecklistType>> allChecklistTypes() =>
      (select(cachedChecklistTypes)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  // ── Инспекции / чек-листы / вопросы ────────────────────────────────

  Future<void> upsertInspection(Inspection inspection,
      {String syncState = 'synced'}) async {
    await into(cachedInspections).insert(
      CachedInspectionsCompanion.insert(
        id: inspection.id,
        userId: Value(currentUserId),
        inspectionNo: Value(inspection.inspectionNo),
        enterpriseId: inspection.enterpriseId,
        departmentId: Value(inspection.departmentId),
        primaryInspectorId: inspection.primaryInspectorId,
        status: inspection.status,
        checklistTypesJson: Value(_encodeList(inspection.checklistTypes)),
        workplace: Value(inspection.workplace),
        source: Value(inspection.source),
        score: Value(inspection.score),
        violationsCount: Value(inspection.violationsCount),
        startedAt: Value(inspection.startedAt),
        completedAt: Value(inspection.completedAt),
        createdAt: Value(inspection.createdAt),
        syncState: Value(syncState),
        updatedAt: DateTime.now(),
      ),
      mode: InsertMode.insertOrReplace,
    );

    for (final cl in inspection.checklists) {
      await into(cachedChecklists).insert(
        CachedChecklistsCompanion.insert(
          id: cl.id,
          userId: Value(currentUserId),
          inspectionId: cl.inspectionId,
          checklistTypeCode: cl.checklistTypeCode,
          checklistName: Value(cl.checklistName),
          status: Value(cl.status),
          updatedAt: DateTime.now(),
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
  }

  Future<List<CachedInspection>> allInspections() =>
      (select(cachedInspections)
            ..where((t) => t.userId.equals(currentUserId))
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .get();

  Future<CachedInspection?> getInspection(String id) =>
      (select(cachedInspections)
            ..where((t) => t.id.equals(id) & t.userId.equals(currentUserId)))
          .getSingleOrNull();

  Future<List<CachedChecklist>> checklistsOf(String inspectionId) =>
      (select(cachedChecklists)
            ..where((t) =>
                t.inspectionId.equals(inspectionId) &
                t.userId.equals(currentUserId)))
          .get();

  Future<void> cacheQuestions(String checklistId, String payloadJson) async {
    await into(cachedQuestions).insert(
      CachedQuestionsCompanion.insert(
        checklistId: checklistId,
        userId: Value(currentUserId),
        payloadJson: payloadJson,
        updatedAt: DateTime.now(),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<CachedQuestion?> getCachedQuestion(String checklistId) =>
      (select(cachedQuestions)
            ..where((t) =>
                t.checklistId.equals(checklistId) &
                t.userId.equals(currentUserId)))
          .getSingleOrNull();

  Future<String?> getCachedQuestions(String checklistId) async {
    final row = await getCachedQuestion(checklistId);
    return row?.payloadJson;
  }

  // ── Локальные ответы ───────────────────────────────────────────────

  Future<void> upsertLocalAnswer({
    required String localId,
    required String inspectionChecklistId,
    required String checklistItemId,
    required String status,
    String? naSubtype,
    String? comment,
    DateTime? answeredAt,
    String? serverAnswerId,
    DateTime? serverUpdatedAt,
    bool dirty = true,
  }) async {
    // `insertOnConflictUpdate` обновляет только присутствующие колонки,
    // поэтому `serverAnswerId`/`answeredAt` при null оставляем absent —
    // чтобы повторная правка ответа не затирала уже синхронизированный ID.
    await into(localAnswers).insertOnConflictUpdate(
      LocalAnswersCompanion(
        localId: Value(localId),
        userId: Value(currentUserId),
        inspectionChecklistId: Value(inspectionChecklistId),
        checklistItemId: Value(checklistItemId),
        status: Value(status),
        naSubtype: Value(naSubtype),
        comment: Value(comment),
        answeredAt:
            answeredAt == null ? const Value.absent() : Value(answeredAt),
        serverAnswerId: serverAnswerId == null
            ? const Value.absent()
            : Value(serverAnswerId),
        serverUpdatedAt: serverUpdatedAt == null
            ? const Value.absent()
            : Value(serverUpdatedAt),
        dirty: Value(dirty),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<List<LocalAnswer>> answersOfChecklist(String inspectionChecklistId) =>
      (select(localAnswers)
            ..where((t) =>
                t.inspectionChecklistId.equals(inspectionChecklistId) &
                t.userId.equals(currentUserId)))
          .get();

  Future<List<LocalAnswer>> dirtyAnswers() =>
      (select(localAnswers)
            ..where(
                (t) => t.dirty.equals(true) & t.userId.equals(currentUserId)))
          .get();

  Future<LocalAnswer?> getAnswerByLocalId(String localId) =>
      (select(localAnswers)
            ..where((t) =>
                t.localId.equals(localId) & t.userId.equals(currentUserId)))
          .getSingleOrNull();

  Future<LocalAnswer?> getAnswerForItem(
          String inspectionChecklistId, String checklistItemId) =>
      (select(localAnswers)
            ..where((t) =>
                t.inspectionChecklistId.equals(inspectionChecklistId) &
                t.checklistItemId.equals(checklistItemId) &
                t.userId.equals(currentUserId)))
          .getSingleOrNull();

  Future<void> deleteLocalAnswer(String localId) async {
    final photos = await (select(localPhotos)
          ..where((t) =>
              t.answerLocalId.equals(localId) &
              t.userId.equals(currentUserId)))
        .get();
    for (final photo in photos) {
      try {
        final file = File(photo.localPath);
        if (file.existsSync()) file.deleteSync();
      } catch (_) {
        // Файл мог быть уже удалён.
      }
    }
    await (delete(localPhotos)
          ..where((t) =>
              t.answerLocalId.equals(localId) &
              t.userId.equals(currentUserId)))
        .go();
    await (delete(localAnswers)
          ..where((t) =>
              t.localId.equals(localId) & t.userId.equals(currentUserId)))
        .go();
  }

  Future<void> markAnswerSynced(
    String localId,
    String serverAnswerId, {
    DateTime? serverUpdatedAt,
    String? status,
    String? naSubtype,
    String? comment,
  }) async {
    await (update(localAnswers)
          ..where((t) =>
              t.localId.equals(localId) & t.userId.equals(currentUserId)))
        .write(
      LocalAnswersCompanion(
        dirty: const Value(false),
        serverAnswerId: Value(serverAnswerId),
        syncedAt: Value(DateTime.now().toUtc()),
        serverUpdatedAt: serverUpdatedAt == null
            ? const Value.absent()
            : Value(serverUpdatedAt),
        status: status == null ? const Value.absent() : Value(status),
        naSubtype: status == null ? const Value.absent() : Value(naSubtype),
        comment: status == null ? const Value.absent() : Value(comment),
      ),
    );
  }

  /// Записать серверное состояние ответа локально (например, при разрешении
  /// конфликта в пользу сервера или при загрузке вопросов).
  Future<void> applyServerAnswer({
    required String localId,
    required String inspectionChecklistId,
    required String checklistItemId,
    required String status,
    String? naSubtype,
    String? comment,
    required String serverAnswerId,
    DateTime? serverUpdatedAt,
    String? serverAnsweredAt,
  }) async {
    await into(localAnswers).insertOnConflictUpdate(
      LocalAnswersCompanion(
        localId: Value(localId),
        userId: Value(currentUserId),
        inspectionChecklistId: Value(inspectionChecklistId),
        checklistItemId: Value(checklistItemId),
        status: Value(status),
        naSubtype: Value(naSubtype),
        comment: Value(comment),
        serverAnswerId: Value(serverAnswerId),
        serverUpdatedAt: Value(serverUpdatedAt),
        answeredAt: serverAnsweredAt == null
            ? const Value.absent()
            : Value(DateTime.tryParse(serverAnsweredAt)),
        syncedAt: Value(DateTime.now().toUtc()),
        dirty: const Value(false),
        updatedAt: Value(serverUpdatedAt ?? DateTime.now().toUtc()),
      ),
    );
  }

  // ── Локальные фото ─────────────────────────────────────────────────

  Future<void> insertLocalPhoto({
    required String localId,
    required String answerLocalId,
    required String localPath,
    String? mimeType,
    int? fileSize,
    double? latitude,
    double? longitude,
  }) async {
    await into(localPhotos).insert(
      LocalPhotosCompanion.insert(
        localId: localId,
        userId: Value(currentUserId),
        answerLocalId: answerLocalId,
        localPath: localPath,
        mimeType: Value(mimeType),
        fileSize: Value(fileSize),
        latitude: Value(latitude),
        longitude: Value(longitude),
        createdAt: DateTime.now(),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<List<LocalPhoto>> photosOfAnswer(String answerLocalId) =>
      (select(localPhotos)
            ..where((t) =>
                t.answerLocalId.equals(answerLocalId) &
                t.userId.equals(currentUserId)))
          .get();

  Future<List<LocalPhoto>> unsyncedPhotos() =>
      (select(localPhotos)
            ..where(
                (t) => t.uploaded.equals(false) & t.userId.equals(currentUserId)))
          .get();

  Future<LocalPhoto?> getLocalPhoto(String localId) =>
      (select(localPhotos)
            ..where((t) =>
                t.localId.equals(localId) & t.userId.equals(currentUserId)))
          .getSingleOrNull();

  Future<void> markPhotoUploaded(String localId, String serverPhotoId) async {
    await (update(localPhotos)
          ..where((t) =>
              t.localId.equals(localId) & t.userId.equals(currentUserId)))
        .write(
      LocalPhotosCompanion(
        uploaded: const Value(true),
        serverPhotoId: Value(serverPhotoId),
      ),
    );
  }

  Future<void> deleteLocalPhoto(String localId) =>
      (delete(localPhotos)
            ..where((t) =>
                t.localId.equals(localId) & t.userId.equals(currentUserId)))
          .go();

  // ── Очередь синхронизации ──────────────────────────────────────────

  Future<int> enqueue({
    required String entityType,
    required String entityId,
    required String operation,
    String payloadJson = '{}',
  }) {
    return into(syncQueue).insert(
      SyncQueueCompanion.insert(
        userId: Value(currentUserId),
        entityType: entityType,
        entityId: entityId,
        operation: operation,
        payloadJson: Value(payloadJson),
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  /// Поставить в очередь операцию с сущностью, заменив предыдущую
  /// незавершённую операцию того же типа для этой сущности.
  Future<int> enqueueReplace({
    required String entityType,
    required String entityId,
    required String operation,
    String payloadJson = '{}',
  }) async {
    await (delete(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.entityType.equals(entityType) &
              t.entityId.equals(entityId) &
              t.status.isNotValue('done')))
        .go();
    return enqueue(
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payloadJson: payloadJson,
    );
  }

  Future<int> enqueueAnswerUpsert(String localId) => enqueueReplace(
        entityType: 'answer',
        entityId: localId,
        operation: 'upsert',
      );

  Future<int> enqueueAnswerDelete({
    required String localId,
    required String checklistId,
    required String checklistItemId,
  }) =>
      enqueueReplace(
        entityType: 'answer',
        entityId: localId,
        operation: 'delete',
        payloadJson: jsonEncode({
          'checklist_id': checklistId,
          'checklist_item_id': checklistItemId,
        }),
      );

  Future<int> enqueuePhotoUpload(String localId) => enqueueReplace(
        entityType: 'photo',
        entityId: localId,
        operation: 'upload',
      );

  Future<List<SyncQueueData>> pendingQueue({int limit = 100}) {
    final now = DateTime.now().toUtc();
    return (select(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.status.equals('pending') &
              (t.nextAttemptAt.isNull() |
                  t.nextAttemptAt.isSmallerOrEqualValue(now)))
          ..orderBy([(t) => OrderingTerm.asc(t.id)])
          ..limit(limit))
        .get();
  }

  Future<List<SyncQueueData>> pendingQueueByType(String entityType) =>
      (select(syncQueue)
            ..where((t) =>
                t.userId.equals(currentUserId) &
                t.entityType.equals(entityType) &
                t.status.equals('pending'))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();

  Future<List<SyncQueueData>> failedQueue() =>
      (select(syncQueue)
            ..where((t) =>
                t.userId.equals(currentUserId) & t.status.equals('failed'))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();

  Future<List<SyncQueueData>> conflictQueue() =>
      (select(syncQueue)
            ..where((t) =>
                t.userId.equals(currentUserId) & t.status.equals('conflict'))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();

  Future<void> markQueueDone(int id) =>
      (update(syncQueue)..where((t) => t.id.equals(id)))
          .write(const SyncQueueCompanion(status: Value('done')));

  Future<void> markQueueDoneByEntity(String entityType, String entityId) =>
      (update(syncQueue)
            ..where((t) =>
                t.userId.equals(currentUserId) &
                t.entityType.equals(entityType) &
                t.entityId.equals(entityId)))
          .write(const SyncQueueCompanion(status: Value('done')));

  Future<void> markQueueFailed(
    int id,
    String error,
    int retryCount,
    DateTime nextAttemptAt, {
    bool permanent = false,
  }) {
    return (update(syncQueue)..where((t) => t.id.equals(id))).write(
      SyncQueueCompanion(
        status: Value(permanent ? 'failed' : 'pending'),
        retryCount: Value(retryCount),
        nextAttemptAt:
            permanent ? const Value<DateTime?>(null) : Value(nextAttemptAt),
        lastError: Value(error),
      ),
    );
  }

  Future<void> markQueueConflict(int id, String payloadJson, String error) =>
      (update(syncQueue)..where((t) => t.id.equals(id))).write(
        SyncQueueCompanion(
          status: const Value('conflict'),
          payloadJson: Value(payloadJson),
          lastError: Value(error),
        ),
      );

  Future<void> updateQueuePayload(int id, String payloadJson) =>
      (update(syncQueue)..where((t) => t.id.equals(id)))
          .write(SyncQueueCompanion(payloadJson: Value(payloadJson)));

  /// Вернуть проваленную/конфликтную операцию в очередь (ручной retry).
  Future<void> retryQueueItem(int id) =>
      (update(syncQueue)..where((t) => t.id.equals(id))).write(
        const SyncQueueCompanion(
          status: Value('pending'),
          retryCount: Value(0),
          nextAttemptAt: Value<DateTime?>(null),
          lastError: Value<String?>(null),
        ),
      );

  Future<SyncQueueData?> getQueueItem(int id) =>
      (select(syncQueue)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<bool> hasActiveQueueItem(String entityType, String entityId) async {
    final row = await (select(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.entityType.equals(entityType) &
              t.entityId.equals(entityId) &
              t.status.isNotValue('done'))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  String _encodeList(List<String> values) =>
      '[${values.map((e) => '"$e"').join(',')}]';
}

/// Разбор JSON-списка строк из `CachedInspections.checklistTypesJson`.
List<String> decodeChecklistTypes(String json) {
  if (json.isEmpty || json == '[]') return const [];
  final inner = json.substring(1, json.length - 1);
  return inner
      .split(',')
      .map((e) => e.trim().replaceAll('"', ''))
      .where((e) => e.isNotEmpty)
      .toList();
}
