import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/answer.dart';
import '../models/checklist_question.dart';
import '../models/checklist_type.dart';
import '../models/inspection.dart';
import '../models/organization.dart';
import '../models/template.dart';
import 'tables.dart';
import 'template_questions.dart';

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
    CachedContractors,
    CachedChecklistTypes,
    CachedInspections,
    CachedChecklists,
    CachedQuestions,
    LocalAnswers,
    LocalPhotos,
    CachedTemplates,
    CachedTemplateSections,
    CachedTemplateItems,
    CachedTemplateItemFlags,
    CachedTemplateItemRefs,
    CachedTemplateItemEstimates,
    CachedTemplateDependencies,
    CachedPhotos,
    LocalIdMap,
    SyncMeta,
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
  int get schemaVersion => 6;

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
          if (from < 3) {
            await m.addColumn(cachedInspections, cachedInspections.serverUpdatedAt);
            await m.addColumn(cachedInspections, cachedInspections.isDeleted);
            await m.addColumn(cachedChecklists, cachedChecklists.templateId);
            await m.addColumn(cachedChecklists, cachedChecklists.serverUpdatedAt);
            await m.addColumn(cachedChecklists, cachedChecklists.isDeleted);
            await m.createTable(cachedTemplates);
            await m.createTable(cachedTemplateSections);
            await m.createTable(cachedTemplateItems);
            await m.createTable(cachedTemplateItemFlags);
            await m.createTable(cachedTemplateItemRefs);
            await m.createTable(cachedTemplateItemEstimates);
            await m.createTable(cachedPhotos);
            await m.createTable(localIdMap);
            await m.createTable(syncMeta);
          }
          if (from < 4) {
            await m.addColumn(localAnswers, localAnswers.isAuto);
            await m.createTable(cachedTemplateDependencies);
          }
          if (from < 5) {
            await m.createTable(cachedContractors);
            await m.addColumn(
                cachedInspections, cachedInspections.contractorOrganizationId);
          }
          if (from < 6) {
            await m.addColumn(
                cachedInspections, cachedInspections.workPermitsJson);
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
      _deleteFile(photo.localPath);
    }
    final cached = await (select(cachedPhotos)
          ..where((t) => t.userId.equals(userId)))
        .get();
    for (final photo in cached) {
      if (photo.localPath != null) _deleteFile(photo.localPath!);
      if (photo.thumbnailPath != null) _deleteFile(photo.thumbnailPath!);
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
      await (delete(cachedPhotos)..where((t) => t.userId.equals(userId))).go();
      await (delete(localIdMap)..where((t) => t.userId.equals(userId))).go();
      await (delete(syncMeta)..where((t) => t.userId.equals(userId))).go();
      await (delete(cachedTemplateItemFlags)
            ..where((t) => t.userId.equals(userId)))
          .go();
      await (delete(cachedTemplateItemRefs)
            ..where((t) => t.userId.equals(userId)))
          .go();
      await (delete(cachedTemplateItemEstimates)
            ..where((t) => t.userId.equals(userId)))
          .go();
      await (delete(cachedTemplateDependencies)
            ..where((t) => t.userId.equals(userId)))
          .go();
      await (delete(cachedTemplateItems)
            ..where((t) => t.userId.equals(userId)))
          .go();
      await (delete(cachedTemplateSections)
            ..where((t) => t.userId.equals(userId)))
          .go();
      await (delete(cachedTemplates)
            ..where((t) => t.userId.equals(userId)))
          .go();
      // Справочники общие для устройства — при смене пользователя их
      // необходимо очистить, чтобы не показывать чужие scope-данные.
      await delete(cachedOrganizations).go();
      await delete(cachedEnterprises).go();
      await delete(cachedDepartments).go();
      await delete(cachedContractors).go();
      await delete(cachedChecklistTypes).go();
    });
    if (currentUserId == userId) currentUserId = '';
  }

  int _deferredDeleteDepth = 0;
  final List<String> _deferredFileDeletes = [];

  /// Выполнить транзакцию, отложив физическое удаление файлов фото до её
  /// успешной фиксации. При откате записи в БД восстанавливаются, а файлы
  /// остаются на диске.
  Future<T> transactionWithDeferredDeletes<T>(
    Future<T> Function() action,
  ) async {
    _deferredDeleteDepth++;
    try {
      final result = await transaction(action);
      _deferredDeleteDepth--;
      if (_deferredDeleteDepth == 0) {
        final paths = List<String>.of(_deferredFileDeletes);
        _deferredFileDeletes.clear();
        for (final path in paths) {
          _deleteFileNow(path);
        }
      }
      return result;
    } catch (_) {
      _deferredDeleteDepth--;
      if (_deferredDeleteDepth <= 0) {
        _deferredDeleteDepth = 0;
        _deferredFileDeletes.clear();
      }
      rethrow;
    }
  }

  void _deleteFile(String path) {
    if (path.isEmpty) return;
    if (_deferredDeleteDepth > 0) {
      _deferredFileDeletes.add(path);
      return;
    }
    _deleteFileNow(path);
  }

  void _deleteFileNow(String path) {
    if (path.isEmpty) return;
    try {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // Файл мог быть уже удалён.
    }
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

  Future<void> upsertContractors(
      List<ContractorOrganization> items) async {
    final now = DateTime.now();
    await batch((b) {
      for (final c in items) {
        b.insert(
          cachedContractors,
          CachedContractorsCompanion.insert(
            id: c.id,
            name: c.name,
            address: Value(c.address),
            isActive: Value(c.isActive),
            updatedAt: now,
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  Future<void> clearContractors() async {
    await delete(cachedContractors).go();
  }

  Future<List<CachedContractor>> allContractors() =>
      (select(cachedContractors)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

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

  Future<void> clearReferenceData() async {
    await delete(cachedOrganizations).go();
    await delete(cachedEnterprises).go();
    await delete(cachedDepartments).go();
    await delete(cachedContractors).go();
    await delete(cachedChecklistTypes).go();
  }

  Future<List<CachedEnterprise>> allEnterprises() =>
      (select(cachedEnterprises)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<List<CachedDepartment>> departmentsOf(String enterpriseId) =>
      (select(cachedDepartments)
            ..where((t) => t.enterpriseId.equals(enterpriseId))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .get();

  Future<List<CachedDepartment>> allDepartments() =>
      (select(cachedDepartments)
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .get();

  Future<List<CachedChecklistType>> allChecklistTypes() =>
      (select(cachedChecklistTypes)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  // ── Инспекции / чек-листы / вопросы ────────────────────────────────

  Future<void> upsertInspection(Inspection inspection,
      {String syncState = 'synced'}) async {
    final serverUpdatedAt = inspection.updatedAt;
    await into(cachedInspections).insert(
      CachedInspectionsCompanion.insert(
        id: inspection.id,
        userId: Value(currentUserId),
        inspectionNo: Value(inspection.inspectionNo),
        enterpriseId: inspection.enterpriseId,
        departmentId: Value(inspection.departmentId),
        contractorOrganizationId: Value(inspection.contractorOrganizationId),
        primaryInspectorId: inspection.primaryInspectorId,
        status: inspection.status,
        checklistTypesJson: Value(_encodeList(inspection.checklistTypes)),
        workPermitsJson: Value(
            inspection.workPermits.map((e) => e.toJson()).toList().isEmpty
                ? '[]'
                : jsonEncode(
                    inspection.workPermits.map((e) => e.toJson()).toList())),
        workplace: Value(inspection.workplace),
        source: Value(inspection.source),
        score: Value(inspection.score),
        violationsCount: Value(inspection.violationsCount),
        startedAt: Value(inspection.startedAt),
        completedAt: Value(inspection.completedAt),
        createdAt: Value(inspection.createdAt),
        syncState: Value(syncState),
        serverUpdatedAt: Value(serverUpdatedAt),
        isDeleted: const Value(false),
        updatedAt: inspection.updatedAt ?? DateTime.now(),
      ),
      mode: InsertMode.insertOrReplace,
    );

    for (final cl in inspection.checklists) {
      await into(cachedChecklists).insert(
        CachedChecklistsCompanion.insert(
          id: cl.id,
          userId: Value(currentUserId),
          inspectionId: cl.inspectionId,
          templateId: Value(cl.checklistId),
          checklistTypeCode: cl.checklistTypeCode,
          checklistName: Value(cl.checklistName),
          status: Value(cl.status),
          serverUpdatedAt: Value(serverUpdatedAt),
          isDeleted: const Value(false),
          updatedAt: inspection.updatedAt ?? DateTime.now(),
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
  }

  /// Локально сменить статус инспекции (оптимистично, до синхронизации).
  Future<void> updateInspectionStatusLocal(
    String id,
    String status, {
    DateTime? startedAt,
    DateTime? completedAt,
    String? syncState,
  }) async {
    await (update(cachedInspections)
          ..where((t) => t.id.equals(id) & t.userId.equals(currentUserId)))
        .write(
      CachedInspectionsCompanion(
        status: Value(status),
        startedAt:
            startedAt == null ? const Value.absent() : Value(startedAt),
        completedAt:
            completedAt == null ? const Value.absent() : Value(completedAt),
        syncState:
            syncState == null ? const Value.absent() : Value(syncState),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await (update(cachedChecklists)
          ..where(
              (t) => t.inspectionId.equals(id) & t.userId.equals(currentUserId)))
        .write(CachedChecklistsCompanion(status: Value(status)));
  }

  /// Восстановить локальное состояние инспекции после применения серверного
  /// снимка, пока локальное действие (start/complete) ещё не синхронизировано.
  Future<void> restoreInspectionLocalState(
    String id, {
    required String status,
    DateTime? startedAt,
    DateTime? completedAt,
    String syncState = 'local',
  }) async {
    await (update(cachedInspections)
          ..where((t) => t.id.equals(id) & t.userId.equals(currentUserId)))
        .write(
      CachedInspectionsCompanion(
        status: Value(status),
        startedAt: Value(startedAt),
        completedAt: Value(completedAt),
        syncState: Value(syncState),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await (update(cachedChecklists)
          ..where(
              (t) => t.inspectionId.equals(id) & t.userId.equals(currentUserId)))
        .write(CachedChecklistsCompanion(status: Value(status)));
  }

  Future<List<CachedInspection>> allInspections() =>
      (select(cachedInspections)
            ..where((t) =>
                t.userId.equals(currentUserId) & t.isDeleted.equals(false))
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .get();

  Future<CachedInspection?> getInspection(String id) =>
      (select(cachedInspections)
            ..where((t) =>
                t.id.equals(id) &
                t.userId.equals(currentUserId) &
                t.isDeleted.equals(false)))
          .getSingleOrNull();

  Future<List<CachedChecklist>> checklistsOf(String inspectionId) =>
      (select(cachedChecklists)
            ..where((t) =>
                t.inspectionId.equals(inspectionId) &
                t.userId.equals(currentUserId) &
                t.isDeleted.equals(false)))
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
    bool isAuto = false,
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
        isAuto: Value(isAuto),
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

  Future<LocalAnswer?> getAnswerByServerId(String serverAnswerId) async {
    final rows = await (select(localAnswers)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.serverAnswerId.equals(serverAnswerId))
          ..limit(1))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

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
      _deleteFile(photo.localPath);
    }
    final cached = await (select(cachedPhotos)
          ..where((t) =>
              t.answerLocalId.equals(localId) &
              t.userId.equals(currentUserId)))
        .get();
    for (final photo in cached) {
      if (photo.localPath != null) _deleteFile(photo.localPath!);
      if (photo.thumbnailPath != null) _deleteFile(photo.thumbnailPath!);
    }
    await (delete(localPhotos)
          ..where((t) =>
              t.answerLocalId.equals(localId) &
              t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedPhotos)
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
    bool isAuto = false,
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
        isAuto: Value(isAuto),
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

  // ── Шаблоны чек-листов ─────────────────────────────────────────────

  Future<void> _deleteTemplateChildren(String templateId) async {
    final items = await (select(cachedTemplateItems)
          ..where((t) =>
              t.templateId.equals(templateId) &
              t.userId.equals(currentUserId)))
        .get();
    final itemIds = items.map((e) => e.id).toList();
    if (itemIds.isNotEmpty) {
      await (delete(cachedTemplateItemFlags)
            ..where((t) =>
                t.userId.equals(currentUserId) & t.itemId.isIn(itemIds)))
          .go();
      await (delete(cachedTemplateItemRefs)
            ..where((t) =>
                t.userId.equals(currentUserId) & t.itemId.isIn(itemIds)))
          .go();
      await (delete(cachedTemplateItemEstimates)
            ..where((t) =>
                t.userId.equals(currentUserId) & t.itemId.isIn(itemIds)))
          .go();
    }
    await (delete(cachedTemplateDependencies)
          ..where((t) =>
              t.templateId.equals(templateId) &
              t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedTemplateItems)
          ..where((t) =>
              t.templateId.equals(templateId) &
              t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedTemplateSections)
          ..where((t) =>
              t.templateId.equals(templateId) &
              t.userId.equals(currentUserId)))
        .go();
  }

  Future<void> deleteTemplate(String id) async {
    await _deleteTemplateChildren(id);
    await (delete(cachedTemplates)
          ..where((t) => t.id.equals(id) & t.userId.equals(currentUserId)))
        .go();
  }

  Future<void> clearTemplates() async {
    await (delete(cachedTemplateItemFlags)
          ..where((t) => t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedTemplateItemRefs)
          ..where((t) => t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedTemplateItemEstimates)
          ..where((t) => t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedTemplateDependencies)
          ..where((t) => t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedTemplateItems)
          ..where((t) => t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedTemplateSections)
          ..where((t) => t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedTemplates)
          ..where((t) => t.userId.equals(currentUserId)))
        .go();
  }

  Future<void> _insertTemplate(ChecklistTemplate t) async {
    final now = DateTime.now();
    await into(cachedTemplates).insert(
      CachedTemplatesCompanion.insert(
        id: t.id,
        userId: Value(currentUserId),
        name: t.name,
        typeCode: t.typeCode,
        version: Value(t.version),
        isActive: Value(t.isActive),
        enterpriseId: Value(t.enterpriseId),
        serverUpdatedAt: Value(t.serverUpdatedAt),
        cachedAt: now,
      ),
      mode: InsertMode.insertOrReplace,
    );
    for (final dep in t.dependencies) {
      final depId = dep.id ??
          '${t.id}:${dep.triggerItemId}:${dep.dependentItemId}:${dep.triggerStatus}';
      await into(cachedTemplateDependencies).insert(
        CachedTemplateDependenciesCompanion.insert(
          id: depId,
          userId: Value(currentUserId),
          templateId: t.id,
          triggerItemId: dep.triggerItemId,
          dependentItemId: dep.dependentItemId,
          triggerStatus: Value(dep.triggerStatus),
          autoStatus: dep.autoStatus,
          autoNaSubtype: Value(dep.autoNaSubtype),
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
    for (final section in t.sections) {
      await into(cachedTemplateSections).insert(
        CachedTemplateSectionsCompanion.insert(
          id: section.id,
          userId: Value(currentUserId),
          templateId: t.id,
          name: section.name,
          orderIndex: Value(section.orderIndex),
          description: Value(section.description),
        ),
        mode: InsertMode.insertOrReplace,
      );
      for (final item in section.items) {
        await into(cachedTemplateItems).insert(
          CachedTemplateItemsCompanion.insert(
            id: item.id,
            userId: Value(currentUserId),
            templateId: t.id,
            sectionId: section.id,
            question: item.question,
            orderIndex: Value(item.orderIndex),
            category: Value(item.category),
          ),
          mode: InsertMode.insertOrReplace,
        );
        final flags = item.flags;
        if (flags != null) {
          await into(cachedTemplateItemFlags).insert(
            CachedTemplateItemFlagsCompanion.insert(
              itemId: item.id,
              userId: Value(currentUserId),
              stopWork: Value(flags.stopWork),
              grossViolation: Value(flags.grossViolation),
              safetyRuleId: Value(flags.safetyRuleId),
              photoRequiredYes: Value(flags.photoRequiredYes),
              photoRequiredNo: Value(flags.photoRequiredNo),
              allowNa: Value(flags.allowNa),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
        for (final ref in item.normativeRefs) {
          await into(cachedTemplateItemRefs).insert(
            CachedTemplateItemRefsCompanion.insert(
              id: ref.id,
              userId: Value(currentUserId),
              itemId: item.id,
              normativeDoc: Value(ref.normativeDoc),
              normativeClause: Value(ref.normativeClause),
              normativeText: Value(ref.normativeText),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
        final te = item.timeEstimate;
        if (te != null) {
          await into(cachedTemplateItemEstimates).insert(
            CachedTemplateItemEstimatesCompanion.insert(
              itemId: item.id,
              userId: Value(currentUserId),
              estimatedSeconds: Value(te.estimatedSeconds ?? 15),
              weight: Value(te.weight ?? 1.0),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
      }
    }
  }

  Future<void> upsertTemplate(ChecklistTemplate t) async {
    await _deleteTemplateChildren(t.id);
    await _insertTemplate(t);
  }

  Future<void> upsertTemplates(List<ChecklistTemplate> templates) async {
    for (final t in templates) {
      await upsertTemplate(t);
    }
  }

  Future<void> replaceTemplates(List<ChecklistTemplate> templates) async {
    await clearTemplates();
    for (final t in templates) {
      await _insertTemplate(t);
    }
  }

  Future<ChecklistTemplate> _buildTemplate(CachedTemplate t) async {
    final sections = await (select(cachedTemplateSections)
          ..where((s) =>
              s.templateId.equals(t.id) &
              s.userId.equals(currentUserId))
          ..orderBy([(s) => OrderingTerm.asc(s.orderIndex)]))
        .get();
    final items = await (select(cachedTemplateItems)
          ..where((i) =>
              i.templateId.equals(t.id) &
              i.userId.equals(currentUserId))
          ..orderBy([(i) => OrderingTerm.asc(i.orderIndex)]))
        .get();
    final itemIds = items.map((e) => e.id).toList();
    final flags = itemIds.isEmpty
        ? <CachedTemplateItemFlag>[]
        : await (select(cachedTemplateItemFlags)
              ..where((f) =>
                  f.userId.equals(currentUserId) & f.itemId.isIn(itemIds)))
            .get();
    final refs = itemIds.isEmpty
        ? <CachedTemplateItemRef>[]
        : await (select(cachedTemplateItemRefs)
              ..where((r) =>
                  r.userId.equals(currentUserId) & r.itemId.isIn(itemIds)))
            .get();
    final estimates = itemIds.isEmpty
        ? <CachedTemplateItemEstimate>[]
        : await (select(cachedTemplateItemEstimates)
              ..where((e) =>
                  e.userId.equals(currentUserId) & e.itemId.isIn(itemIds)))
            .get();
    final flagsByItem = {for (final f in flags) f.itemId: f};
    final refsByItem = <String, List<NormativeRef>>{};
    for (final r in refs) {
      refsByItem.putIfAbsent(r.itemId, () => []).add(NormativeRef(
            id: r.id,
            normativeDoc: r.normativeDoc,
            normativeClause: r.normativeClause,
            normativeText: r.normativeText,
          ));
    }
    final estimatesByItem = {for (final e in estimates) e.itemId: e};

    TemplateItem toItem(CachedTemplateItem item) {
      final f = flagsByItem[item.id];
      final te = estimatesByItem[item.id];
      return TemplateItem(
        id: item.id,
        question: item.question,
        orderIndex: item.orderIndex,
        category: item.category,
        flags: f == null
            ? null
            : ItemFlags(
                stopWork: f.stopWork,
                grossViolation: f.grossViolation,
                safetyRuleId: f.safetyRuleId,
                photoRequiredYes: f.photoRequiredYes,
                photoRequiredNo: f.photoRequiredNo,
                allowNa: f.allowNa,
              ),
        normativeRefs: refsByItem[item.id] ?? const [],
        timeEstimate: te == null
            ? null
            : TimeEstimate(
                estimatedSeconds: te.estimatedSeconds,
                weight: te.weight,
              ),
      );
    }

    final dependencyRows = await (select(cachedTemplateDependencies)
          ..where((d) =>
              d.templateId.equals(t.id) &
              d.userId.equals(currentUserId)))
        .get();
    final dependencyModels = dependencyRows
        .map((d) => ChecklistDependency(
              id: d.id,
              triggerItemId: d.triggerItemId,
              dependentItemId: d.dependentItemId,
              triggerStatus: d.triggerStatus,
              autoStatus: d.autoStatus,
              autoNaSubtype: d.autoNaSubtype,
            ))
        .toList();

    final sectionModels = sections.map((s) {
      final sectionItems = items
          .where((i) => i.sectionId == s.id)
          .map(toItem)
          .toList();
      return TemplateSection(
        id: s.id,
        name: s.name,
        orderIndex: s.orderIndex,
        description: s.description,
        items: sectionItems,
      );
    }).toList();

    return ChecklistTemplate(
      id: t.id,
      name: t.name,
      typeCode: t.typeCode,
      version: t.version,
      isActive: t.isActive,
      enterpriseId: t.enterpriseId,
      serverUpdatedAt: t.serverUpdatedAt,
      sections: sectionModels,
      dependencies: dependencyModels,
    );
  }

  Future<ChecklistTemplate?> getTemplate(String id) async {
    final rows = await (select(cachedTemplates)
          ..where((t) => t.id.equals(id) & t.userId.equals(currentUserId)))
        .get();
    if (rows.isEmpty) return null;
    return _buildTemplate(rows.first);
  }

  Future<List<ChecklistTemplate>> allTemplates() async {
    final rows = await (select(cachedTemplates)
          ..where((t) => t.userId.equals(currentUserId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.name),
            (t) => OrderingTerm.desc(t.version),
          ]))
        .get();
    final result = <ChecklistTemplate>[];
    for (final row in rows) {
      result.add(await _buildTemplate(row));
    }
    return result;
  }

  /// Коды типов, для которых в кэше есть хотя бы один активный шаблон.
  Future<Set<String>> activeTemplateTypeCodes() async {
    final rows = await (select(cachedTemplates)
          ..where((t) =>
              t.userId.equals(currentUserId) & t.isActive.equals(true)))
        .get();
    return rows.map((t) => t.typeCode).toSet();
  }

  Future<ChecklistTemplate?> findTemplateForChecklist({
    String? templateId,
    required String typeCode,
  }) async {
    if (templateId != null && templateId.isNotEmpty) {
      final byId = await getTemplate(templateId);
      if (byId != null) return byId;
    }
    final active = await (select(cachedTemplates)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.typeCode.equals(typeCode) &
              t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.desc(t.version)])
          ..limit(1))
        .getSingleOrNull();
    if (active != null) return _buildTemplate(active);
    final any = await (select(cachedTemplates)
          ..where((t) =>
              t.userId.equals(currentUserId) & t.typeCode.equals(typeCode))
          ..orderBy([(t) => OrderingTerm.desc(t.version)])
          ..limit(1))
        .getSingleOrNull();
    if (any != null) return _buildTemplate(any);
    return null;
  }

  // ── Кэш серверных фото ─────────────────────────────────────────────

  Future<void> upsertCachedPhoto({
    required String serverPhotoId,
    required String answerId,
    String? answerLocalId,
    int? fileSize,
    String? mimeType,
    double? latitude,
    double? longitude,
    String? checksum,
    DateTime? serverUpdatedAt,
  }) async {
    final existing = await (select(cachedPhotos)
          ..where((t) =>
              t.serverPhotoId.equals(serverPhotoId) &
              t.userId.equals(currentUserId)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(cachedPhotos)
            ..where((t) =>
                t.serverPhotoId.equals(serverPhotoId) &
                t.userId.equals(currentUserId)))
          .write(CachedPhotosCompanion(
        answerId: Value(answerId),
        answerLocalId: answerLocalId == null
            ? const Value.absent()
            : Value(answerLocalId),
        fileSize: Value(fileSize),
        mimeType: Value(mimeType),
        latitude: Value(latitude),
        longitude: Value(longitude),
        checksum: Value(checksum),
        serverUpdatedAt: Value(serverUpdatedAt),
        isDeleted: const Value(false),
      ));
    } else {
      await into(cachedPhotos).insert(
        CachedPhotosCompanion.insert(
          serverPhotoId: serverPhotoId,
          userId: Value(currentUserId),
          answerId: answerId,
          answerLocalId: Value(answerLocalId),
          fileSize: Value(fileSize),
          mimeType: Value(mimeType),
          latitude: Value(latitude),
          longitude: Value(longitude),
          checksum: Value(checksum),
          serverUpdatedAt: Value(serverUpdatedAt),
        ),
      );
    }
  }

  Future<CachedPhoto?> getCachedPhoto(String serverPhotoId) =>
      (select(cachedPhotos)
            ..where((t) =>
                t.serverPhotoId.equals(serverPhotoId) &
                t.userId.equals(currentUserId)))
          .getSingleOrNull();

  Future<List<CachedPhoto>> cachedPhotosForAnswer({
    String? answerId,
    String? answerLocalId,
  }) async {
    final rows = await (select(cachedPhotos)
          ..where((t) =>
              t.userId.equals(currentUserId) & t.isDeleted.equals(false)))
        .get();
    return rows.where((p) {
      if (answerId != null &&
          answerId.isNotEmpty &&
          p.answerId == answerId) {
        return true;
      }
      if (answerLocalId != null &&
          answerLocalId.isNotEmpty &&
          p.answerLocalId == answerLocalId) {
        return true;
      }
      return false;
    }).toList();
  }

  Future<List<CachedPhoto>> allCachedPhotos() =>
      (select(cachedPhotos)
            ..where((t) =>
                t.userId.equals(currentUserId) & t.isDeleted.equals(false)))
          .get();

  Future<void> setCachedPhotoLocalPath(
    String serverPhotoId,
    String localPath, {
    String? thumbnailPath,
  }) async {
    await (update(cachedPhotos)
          ..where((t) =>
              t.serverPhotoId.equals(serverPhotoId) &
              t.userId.equals(currentUserId)))
        .write(CachedPhotosCompanion(
      localPath: Value(localPath),
      thumbnailPath: Value(thumbnailPath ?? localPath),
      downloadedAt: Value(DateTime.now()),
    ));
  }

  Future<void> deleteCachedPhoto(String serverPhotoId) async {
    final cached = await getCachedPhoto(serverPhotoId);
    if (cached != null) {
      if (cached.localPath != null) _deleteFile(cached.localPath!);
      if (cached.thumbnailPath != null) _deleteFile(cached.thumbnailPath!);
      await (delete(cachedPhotos)
            ..where((t) =>
                t.serverPhotoId.equals(serverPhotoId) &
                t.userId.equals(currentUserId)))
          .go();
    }
    final locals = await (select(localPhotos)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.serverPhotoId.equals(serverPhotoId)))
        .get();
    for (final photo in locals) {
      _deleteFile(photo.localPath);
      await (delete(localPhotos)
            ..where((t) =>
                t.localId.equals(photo.localId) &
                t.userId.equals(currentUserId)))
          .go();
    }
  }

  /// Локально скрыть серверное фото до подтверждения удаления на сервере.
  ///
  /// Файл и запись сохраняются до успешной синхронизации — если удаление не
  /// дойдёт до сервера, локальный кэш не будет потерян.
  Future<void> markCachedPhotoDeleted(String serverPhotoId) async {
    await (update(cachedPhotos)
          ..where((t) =>
              t.serverPhotoId.equals(serverPhotoId) &
              t.userId.equals(currentUserId)))
        .write(const CachedPhotosCompanion(isDeleted: Value(true)));
  }

  // ── Применение серверного состояния инспекции ──────────────────────

  /// Применить инспекцию с сервера: обновить чек-листы, ответы (не затирая
  /// локальные dirty-правки), метаданные фото и кэш вопросов.
  Future<void> applyServerInspection(
    Inspection inspection, {
    bool fullSnapshot = false,
  }) async {
    await upsertInspection(inspection, syncState: 'synced');
    final serverChecklistIds =
        inspection.checklists.map((c) => c.id).toSet();
    if (fullSnapshot) {
      final localChecklists = await checklistsOf(inspection.id);
      for (final cl in localChecklists) {
        if (!serverChecklistIds.contains(cl.id)) {
          await deleteChecklistCascade(cl.id);
        }
      }
    }

    for (final cl in inspection.checklists) {
      final serverItemIds = <String>{};
      final serverAnswersMap = <String, InspectionItemAnswer>{};
      for (final ans in cl.answers) {
        serverAnswersMap[ans.checklistItemId] = ans;
        final fallbackLocalId = '${cl.id}:${ans.checklistItemId}';
        final localId = (ans.clientAnswerId != null &&
                ans.clientAnswerId!.isNotEmpty)
            ? ans.clientAnswerId!
            : fallbackLocalId;
        final existing = await getAnswerByLocalId(localId) ??
            await getAnswerForItem(cl.id, ans.checklistItemId);
        final targetLocalId = existing?.localId ?? localId;
        if (existing?.dirty == true) {
          // Локальная неотправленная правка важнее снимка сервера.
          serverItemIds.add(ans.checklistItemId);
        } else {
          await applyServerAnswer(
            localId: targetLocalId,
            inspectionChecklistId: cl.id,
            checklistItemId: ans.checklistItemId,
            status: ans.status,
            naSubtype: ans.naSubtype,
            comment: ans.comment,
            serverAnswerId: ans.id,
            serverUpdatedAt: ans.updatedAt,
            serverAnsweredAt: ans.answeredAt?.toIso8601String(),
            isAuto: ans.isAuto,
          );
          serverItemIds.add(ans.checklistItemId);
        }
        for (final photo in ans.photos) {
          await upsertCachedPhoto(
            serverPhotoId: photo.id,
            answerId: ans.id,
            answerLocalId: targetLocalId,
            fileSize: photo.fileSize,
            mimeType: photo.mimeType,
            latitude: photo.latitude,
            longitude: photo.longitude,
            checksum: photo.checksum,
            serverUpdatedAt: photo.updatedAt,
          );
        }
      }
      if (fullSnapshot) {
        final locals = await answersOfChecklist(cl.id);
        for (final local in locals) {
          if (!local.dirty &&
              !serverItemIds.contains(local.checklistItemId)) {
            await deleteLocalAnswer(local.localId);
          }
        }
      }
      final template = await findTemplateForChecklist(
        templateId: cl.checklistId,
        typeCode: cl.checklistTypeCode,
      );
      if (template != null) {
        final questions = buildQuestionsFromTemplate(
          template: template,
          checklistId: cl.id,
          checklistName: cl.checklistName ?? template.name,
          checklistTypeCode: cl.checklistTypeCode,
          serverAnswers: serverAnswersMap,
        );
        await cacheQuestions(
          cl.id,
          jsonEncode(checklistQuestionsToJson(questions)),
        );
      }
    }
  }

  Future<void> deleteChecklistCascade(String checklistId) async {
    final answers = await (select(localAnswers)
          ..where((t) =>
              t.inspectionChecklistId.equals(checklistId) &
              t.userId.equals(currentUserId)))
        .get();
    for (final a in answers) {
      await deleteLocalAnswer(a.localId);
      await markQueueDoneByEntity('answer', a.localId);
    }
    await (delete(cachedQuestions)
          ..where((t) =>
              t.checklistId.equals(checklistId) &
              t.userId.equals(currentUserId)))
        .go();
    await (delete(cachedChecklists)
          ..where((t) =>
              t.id.equals(checklistId) & t.userId.equals(currentUserId)))
        .go();
  }

  Future<void> deleteInspectionCascade(String inspectionId) async {
    final checklists = await checklistsOf(inspectionId);
    for (final cl in checklists) {
      final answers = await (select(localAnswers)
            ..where((t) =>
                t.inspectionChecklistId.equals(cl.id) &
                t.userId.equals(currentUserId)))
          .get();
      for (final a in answers) {
        await deleteLocalAnswer(a.localId);
        await markQueueDoneByEntity('answer', a.localId);
      }
      await (delete(cachedQuestions)
            ..where((t) =>
                t.checklistId.equals(cl.id) &
                t.userId.equals(currentUserId)))
          .go();
      await (delete(cachedChecklists)
            ..where((t) =>
                t.id.equals(cl.id) & t.userId.equals(currentUserId)))
          .go();
    }
    final queueItems = await (select(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.entityType.equals('inspection')))
        .get();
    for (final q in queueItems) {
      if (q.entityId == inspectionId ||
          q.entityId.startsWith('$inspectionId:') ||
          q.payloadJson.contains(inspectionId)) {
        await markQueueDone(q.id);
      }
    }
    await (delete(cachedInspections)
          ..where((t) =>
              t.id.equals(inspectionId) & t.userId.equals(currentUserId)))
        .go();
  }

  Future<void> deleteAnswerByTombstone({
    String? serverAnswerId,
    String? checklistId,
    String? checklistItemId,
    String? clientAnswerId,
  }) async {
    LocalAnswer? target;
    if (clientAnswerId != null && clientAnswerId.isNotEmpty) {
      target = await getAnswerByLocalId(clientAnswerId);
    }
    if (target == null &&
        checklistId != null &&
        checklistId.isNotEmpty &&
        checklistItemId != null &&
        checklistItemId.isNotEmpty) {
      target = await getAnswerForItem(checklistId, checklistItemId);
    }
    if (target == null &&
        serverAnswerId != null &&
        serverAnswerId.isNotEmpty) {
      final rows = await (select(localAnswers)
            ..where((t) =>
                t.userId.equals(currentUserId) &
                t.serverAnswerId.equals(serverAnswerId)))
          .get();
      if (rows.isNotEmpty) target = rows.first;
    }
    if (target != null) {
      await deleteLocalAnswer(target.localId);
      await markQueueDoneByEntity('answer', target.localId);
    }
  }

  // ── Маппинг локальных ID и метаданные синхронизации ─────────────────

  Future<void> saveLocalIdMapping({
    required String localId,
    required String entityType,
    required String serverId,
  }) async {
    await into(localIdMap).insert(
      LocalIdMapCompanion.insert(
        localId: localId,
        userId: Value(currentUserId),
        entityType: entityType,
        serverId: serverId,
        updatedAt: DateTime.now().toUtc(),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<String?> lookupServerId(String localId) async {
    final row = await (select(localIdMap)
          ..where((t) =>
              t.localId.equals(localId) & t.userId.equals(currentUserId)))
        .getSingleOrNull();
    return row?.serverId;
  }

  /// Переназначить локальный ID подрядной организации на серверный.
  Future<void> remapContractorId({
    required String localId,
    required ContractorOrganization contractor,
  }) async {
    await saveLocalIdMapping(
      localId: localId,
      entityType: 'contractor',
      serverId: contractor.id,
    );
    await (update(cachedInspections)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.contractorOrganizationId.equals(localId)))
        .write(CachedInspectionsCompanion(
      contractorOrganizationId: Value(contractor.id),
    ));
    final queueItems = await (select(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.entityType.equals('inspection')))
        .get();
    for (final item in queueItems) {
      if (item.payloadJson.contains(localId)) {
        await (update(syncQueue)..where((t) => t.id.equals(item.id))).write(
          SyncQueueCompanion(
            payloadJson: Value(
              item.payloadJson.replaceAll(localId, contractor.id),
            ),
          ),
        );
      }
    }
    if (localId != contractor.id) {
      await (delete(cachedContractors)
            ..where((t) => t.id.equals(localId)))
          .go();
    }
    await upsertContractors([contractor]);
  }

  /// Переназначить локальные временные ID инспекции/чек-листов на серверные.
  Future<void> remapInspectionIds({
    required String oldInspectionId,
    required String newInspectionId,
    required Map<String, String> checklistIdMap,
  }) async {
    if (oldInspectionId == newInspectionId && checklistIdMap.values.isEmpty) {
      return;
    }
    await saveLocalIdMapping(
      localId: oldInspectionId,
      entityType: 'inspection',
      serverId: newInspectionId,
    );
    if (oldInspectionId != newInspectionId) {
      final existing = await getInspection(oldInspectionId);
      if (existing != null) {
        await into(cachedInspections).insert(
          CachedInspectionsCompanion(
            id: Value(newInspectionId),
            userId: Value(currentUserId),
            inspectionNo: Value(existing.inspectionNo),
            enterpriseId: Value(existing.enterpriseId),
            departmentId: Value(existing.departmentId),
            contractorOrganizationId:
                Value(existing.contractorOrganizationId),
            primaryInspectorId: Value(existing.primaryInspectorId),
            status: Value(existing.status),
            checklistTypesJson: Value(existing.checklistTypesJson),
            workPermitsJson: Value(existing.workPermitsJson),
            workplace: Value(existing.workplace),
            source: Value(existing.source),
            score: Value(existing.score),
            violationsCount: Value(existing.violationsCount),
            startedAt: Value(existing.startedAt),
            completedAt: Value(existing.completedAt),
            createdAt: Value(existing.createdAt),
            syncState: Value(existing.syncState),
            serverUpdatedAt: Value(existing.serverUpdatedAt),
            isDeleted: Value(existing.isDeleted),
            updatedAt: Value(existing.updatedAt),
          ),
          mode: InsertMode.insertOrReplace,
        );
        await (delete(cachedInspections)
              ..where((t) =>
                  t.id.equals(oldInspectionId) &
                  t.userId.equals(currentUserId)))
            .go();
      }
      await (update(cachedChecklists)
            ..where((t) =>
                t.inspectionId.equals(oldInspectionId) &
                t.userId.equals(currentUserId)))
          .write(CachedChecklistsCompanion(
        inspectionId: Value(newInspectionId),
      ));
      // Обновляем очередь статусов и payload'ов инспекции.
      final queueItems = await (select(syncQueue)
            ..where((t) =>
                t.userId.equals(currentUserId) &
                t.entityType.equals('inspection')))
          .get();
      for (final q in queueItems) {
        var entityId = q.entityId;
        var payload = q.payloadJson;
        if (entityId == oldInspectionId ||
            entityId.startsWith('$oldInspectionId:')) {
          entityId = entityId.replaceFirst(oldInspectionId, newInspectionId);
        }
        if (payload.contains(oldInspectionId)) {
          payload = payload.replaceAll(oldInspectionId, newInspectionId);
        }
        if (entityId != q.entityId || payload != q.payloadJson) {
          await (update(syncQueue)..where((t) => t.id.equals(q.id)))
              .write(SyncQueueCompanion(
            entityId: Value(entityId),
            payloadJson: Value(payload),
          ));
        }
      }
    }
    for (final entry in checklistIdMap.entries) {
      final oldId = entry.key;
      final newId = entry.value;
      if (oldId == newId) continue;
      await saveLocalIdMapping(
        localId: oldId,
        entityType: 'checklist',
        serverId: newId,
      );
      await (update(cachedChecklists)
            ..where((t) =>
                t.id.equals(oldId) & t.userId.equals(currentUserId)))
          .write(CachedChecklistsCompanion(id: Value(newId)));
      await (update(cachedQuestions)
            ..where((t) =>
                t.checklistId.equals(oldId) &
                t.userId.equals(currentUserId)))
          .write(CachedQuestionsCompanion(checklistId: Value(newId)));
      await (update(localAnswers)
            ..where((t) =>
                t.inspectionChecklistId.equals(oldId) &
                t.userId.equals(currentUserId)))
          .write(LocalAnswersCompanion(inspectionChecklistId: Value(newId)));
    }
  }

  Future<SyncMetaData?> getSyncMeta([String? userId]) {
    final uid = userId ?? currentUserId;
    return (select(syncMeta)..where((t) => t.userId.equals(uid)))
        .getSingleOrNull();
  }

  Future<void> setBootstrapMeta({
    required String syncVersion,
    String? serverTime,
  }) async {
    final now = DateTime.now();
    await into(syncMeta).insert(
      SyncMetaCompanion.insert(
        userId: currentUserId,
        lastSyncAt: Value(now),
        lastServerVersion: Value(syncVersion),
        serverTime: Value(serverTime),
        bootstrapCompletedAt: Value(now),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  /// Сохранить версию синхронизации, не отмечая bootstrap завершённым:
  /// маркер выставляется только после полной загрузки данных и фото.
  Future<void> setLastSyncMeta({
    required String syncVersion,
    String? serverTime,
  }) async {
    final existing = await getSyncMeta();
    final now = DateTime.now();
    await into(syncMeta).insert(
      SyncMetaCompanion.insert(
        userId: currentUserId,
        lastSyncAt: Value(now),
        lastServerVersion: Value(syncVersion),
        serverTime: Value(serverTime),
        bootstrapCompletedAt: Value(existing?.bootstrapCompletedAt),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  /// Отметить первичную загрузку (bootstrap) завершённой после того, как
  /// данные сохранены и фото скачаны.
  Future<void> markBootstrapCompleted() async {
    final existing = await getSyncMeta();
    final now = DateTime.now();
    await into(syncMeta).insert(
      SyncMetaCompanion.insert(
        userId: currentUserId,
        lastSyncAt: Value(existing?.lastSyncAt ?? now),
        lastServerVersion: Value(existing?.lastServerVersion),
        serverTime: Value(existing?.serverTime),
        bootstrapCompletedAt: Value(existing?.bootstrapCompletedAt ?? now),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<bool> isBootstrapped() async {
    final meta = await getSyncMeta();
    return meta?.bootstrapCompletedAt != null;
  }

  /// Есть ли у текущего пользователя локальные данные, с которыми можно
  /// работать офлайн, даже если маркер завершённого bootstrap отсутствует.
  Future<bool> hasLocalData() async {
    final template = await (select(cachedTemplates)
          ..where((t) => t.userId.equals(currentUserId))
          ..limit(1))
        .getSingleOrNull();
    if (template != null) return true;

    final inspection = await (select(cachedInspections)
          ..where((t) =>
              t.userId.equals(currentUserId) & t.isDeleted.equals(false))
          ..limit(1))
        .getSingleOrNull();
    if (inspection != null) return true;

    final enterprise = await (select(cachedEnterprises)..limit(1))
        .getSingleOrNull();
    if (enterprise != null) return true;

    final checklistType = await (select(cachedChecklistTypes)..limit(1))
        .getSingleOrNull();
    return checklistType != null;
  }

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

  Future<int> enqueueInspectionCreate(String inspectionId) => enqueueReplace(
        entityType: 'inspection',
        entityId: '$inspectionId:create',
        operation: 'create',
        payloadJson: jsonEncode({'inspection_id': inspectionId}),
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

  Future<int> enqueuePhotoDelete(String serverPhotoId) => enqueueReplace(
        entityType: 'photo',
        entityId: serverPhotoId,
        operation: 'delete',
        payloadJson: jsonEncode({'server_photo_id': serverPhotoId}),
      );

  Future<int> enqueueContractorCreate({
    required String localId,
    required String payloadJson,
  }) =>
      enqueueReplace(
        entityType: 'contractor',
        entityId: localId,
        operation: 'create',
        payloadJson: payloadJson,
      );

  /// Отметить, что пользователь запросил синхронизацию (кнопки создания,
  /// начала или завершения инспекции). Маркер сохраняется в БД, чтобы
  /// отложенная синхронизация выполнилась и после перезапуска приложения.
  Future<int> enqueueSyncRequest() => enqueueReplace(
        entityType: 'sync_request',
        entityId: 'current',
        operation: 'run',
      );

  Future<bool> hasPendingSyncRequest() async {
    final row = await (select(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.entityType.equals('sync_request') &
              t.status.equals('pending'))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  Future<void> markSyncRequestsDone() =>
      (update(syncQueue)
            ..where((t) =>
                t.userId.equals(currentUserId) &
                t.entityType.equals('sync_request')))
          .write(const SyncQueueCompanion(status: Value('done')));

  /// Есть ли незавершённые операции синхронизации (ответы, фото, статусы).
  Future<bool> hasPendingWork() async {
    final row = await (select(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.entityType.isNotValue('sync_request') &
              t.status.equals('pending'))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  /// Снять backoff у отложенных операций — вызывается при появлении связи,
  /// чтобы синхронизация выполнилась сразу, а не через таймер задержки.
  Future<void> resetQueueForRetry() =>
      (update(syncQueue)
            ..where((t) =>
                t.userId.equals(currentUserId) &
                t.entityType.isNotValue('sync_request') &
                (t.status.equals('pending') | t.status.equals('failed'))))
          .write(
        const SyncQueueCompanion(
          status: Value('pending'),
          retryCount: Value(0),
          nextAttemptAt: Value<DateTime?>(null),
          lastError: Value<String?>(null),
        ),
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

  /// Есть ли незавершённое локальное действие по инспекции (create/start/complete).
  Future<bool> hasActiveInspectionAction(String inspectionId) async {
    final row = await (select(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.entityType.equals('inspection') &
              (t.entityId.equals(inspectionId) |
                  t.entityId.like('$inspectionId:%')) &
              t.status.isNotValue('done'))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  /// Последняя ошибка синхронизации действия инспекции (create/start/complete).
  Future<String?> inspectionActionError(
    String inspectionId,
    String operation,
  ) async {
    final rows = await (select(syncQueue)
          ..where((t) =>
              t.userId.equals(currentUserId) &
              t.entityType.equals('inspection') &
              t.operation.equals(operation))
          ..orderBy([(t) => OrderingTerm.desc(t.id)]))
        .get();
    for (final row in rows) {
      if (row.status == 'done') continue;
      final matches = row.entityId == '$inspectionId:$operation' ||
          row.entityId == inspectionId ||
          row.payloadJson.contains(inspectionId);
      if (!matches) continue;
      final error = row.lastError?.trim();
      if (error != null && error.isNotEmpty) return error;
    }
    return null;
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
