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

  @override
  int get schemaVersion => 1;

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'inspectra.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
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

  Future<void> upsertInspection(Inspection inspection, {String syncState = 'synced'}) async {
    await into(cachedInspections).insert(
      CachedInspectionsCompanion.insert(
        id: inspection.id,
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
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .get();

  Future<CachedInspection?> getInspection(String id) =>
      (select(cachedInspections)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<List<CachedChecklist>> checklistsOf(String inspectionId) =>
      (select(cachedChecklists)
            ..where((t) => t.inspectionId.equals(inspectionId)))
          .get();

  Future<void> cacheQuestions(String checklistId, String payloadJson) async {
    await into(cachedQuestions).insert(
      CachedQuestionsCompanion.insert(
        checklistId: checklistId,
        payloadJson: payloadJson,
        updatedAt: DateTime.now(),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<String?> getCachedQuestions(String checklistId) async {
    final row = await (select(cachedQuestions)
          ..where((t) => t.checklistId.equals(checklistId)))
        .getSingleOrNull();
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
    bool dirty = true,
  }) async {
    // `insertOnConflictUpdate` обновляет только присутствующие колонки,
    // поэтому `serverAnswerId`/`answeredAt` при null оставляем absent —
    // чтобы повторная правка ответа не затирала уже синхронизированный ID.
    await into(localAnswers).insertOnConflictUpdate(
      LocalAnswersCompanion(
        localId: Value(localId),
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
        dirty: Value(dirty),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<LocalAnswer>> answersOfChecklist(String inspectionChecklistId) =>
      (select(localAnswers)
            ..where((t) => t.inspectionChecklistId.equals(inspectionChecklistId)))
          .get();

  Future<List<LocalAnswer>> dirtyAnswers() =>
      (select(localAnswers)..where((t) => t.dirty.equals(true))).get();

  Future<LocalAnswer?> getAnswerByLocalId(String localId) =>
      (select(localAnswers)..where((t) => t.localId.equals(localId)))
          .getSingleOrNull();

  Future<void> markAnswerSynced(String localId, String serverAnswerId) async {
    await (update(localAnswers)..where((t) => t.localId.equals(localId))).write(
      LocalAnswersCompanion(
        dirty: const Value(false),
        serverAnswerId: Value(serverAnswerId),
        syncedAt: Value(DateTime.now()),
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
      (select(localPhotos)..where((t) => t.answerLocalId.equals(answerLocalId)))
          .get();

  Future<List<LocalPhoto>> unsyncedPhotos() =>
      (select(localPhotos)..where((t) => t.uploaded.equals(false))).get();

  Future<void> markPhotoUploaded(String localId, String serverPhotoId) async {
    await (update(localPhotos)..where((t) => t.localId.equals(localId))).write(
      LocalPhotosCompanion(
        uploaded: const Value(true),
        serverPhotoId: Value(serverPhotoId),
      ),
    );
  }

  Future<void> deleteLocalPhoto(String localId) =>
      (delete(localPhotos)..where((t) => t.localId.equals(localId))).go();

  // ── Очередь синхронизации ──────────────────────────────────────────

  Future<int> enqueue({
    required String entityType,
    required String entityId,
    required String operation,
    String payloadJson = '{}',
  }) {
    return into(syncQueue).insert(
      SyncQueueCompanion.insert(
        entityType: entityType,
        entityId: entityId,
        operation: operation,
        payloadJson: Value(payloadJson),
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<List<SyncQueueData>> pendingQueue({int limit = 100}) {
    final now = DateTime.now();
    return (select(syncQueue)
          ..where((t) =>
              t.status.equals('pending') &
              (t.nextAttemptAt.isNull() | t.nextAttemptAt.isSmallerOrEqualValue(now)))
          ..orderBy([(t) => OrderingTerm.asc(t.id)])
          ..limit(limit))
        .get();
  }

  Future<void> markQueueDone(int id) =>
      (update(syncQueue)..where((t) => t.id.equals(id)))
          .write(const SyncQueueCompanion(status: Value('done')));

  Future<void> markQueueFailed(int id, String error, int retryCount,
      DateTime nextAttemptAt) {
    return (update(syncQueue)..where((t) => t.id.equals(id))).write(
      SyncQueueCompanion(
        status: const Value('pending'),
        retryCount: Value(retryCount),
        nextAttemptAt: Value(nextAttemptAt),
        lastError: Value(error),
      ),
    );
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
