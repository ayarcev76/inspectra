import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/data/local/app_database.dart';
import 'package:inspectra_mobile/data/models/inspection.dart';
import 'package:inspectra_mobile/features/sync/sync_service.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('AppDatabase offline isolation', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('schemaVersion равен 2', () {
      expect(db.schemaVersion, 2);
    });

    test('данные пользователя изолированы и очищаются при смене', () async {
      await db.switchUser('user-a');
      await db.upsertInspection(Inspection(
        id: 'ins-1',
        enterpriseId: 'ent-1',
        primaryInspectorId: 'user-a',
        status: 'in_progress',
      ));
      await db.upsertLocalAnswer(
        localId: 'cl:item-1',
        inspectionChecklistId: 'cl',
        checklistItemId: 'item-1',
        status: 'pass',
      );
      await db.enqueueAnswerUpsert('cl:item-1');

      expect(await db.allInspections(), hasLength(1));
      expect(await db.dirtyAnswers(), hasLength(1));
      expect(await db.pendingQueue(), hasLength(1));

      // Второй пользователь не видит данные первого; данные первого очищены.
      await db.switchUser('user-b');
      expect(await db.allInspections(), isEmpty);
      expect(await db.dirtyAnswers(), isEmpty);
      expect(await db.pendingQueue(), isEmpty);
      expect(await db.getAnswerByLocalId('cl:item-1'), isNull);

      // Возврат первого пользователя не воскрешает удалённые данные.
      await db.switchUser('user-a');
      expect(await db.dirtyAnswers(), isEmpty);
      expect(db.currentUserId, 'user-a');
    });

    test('enqueue заменяет предыдущую незавершённую операцию', () async {
      await db.switchUser('user-a');
      await db.enqueueAnswerUpsert('cl:item-1');
      await db.enqueueAnswerUpsert('cl:item-1');
      expect(await db.pendingQueue(), hasLength(1));

      await db.enqueueAnswerDelete(
        localId: 'cl:item-1',
        checklistId: 'cl',
        checklistItemId: 'item-1',
      );
      final pending = await db.pendingQueue();
      expect(pending, hasLength(1));
      expect(pending.first.operation, 'delete');
    });

    test('backoff исключает операцию из pending до nextAttemptAt', () async {
      await db.switchUser('user-a');
      final id = await db.enqueueAnswerUpsert('cl:item-1');
      await db.markQueueFailed(
        id,
        'network',
        1,
        DateTime.now().toUtc().add(const Duration(minutes: 5)),
      );
      expect(await db.pendingQueue(), isEmpty);

      await db.retryQueueItem(id);
      expect(await db.pendingQueue(), hasLength(1));
    });

    test('конфликт сохраняется отдельно и не теряет серверное состояние',
        () async {
      await db.switchUser('user-a');
      final id = await db.enqueueAnswerUpsert('cl:item-1');
      await db.markQueueConflict(
        id,
        '{"server":{"status":"fail","comment":"серверный"}}',
        'Конфликт',
      );
      final conflicts = await db.conflictQueue();
      expect(conflicts, hasLength(1));
      expect(conflicts.first.payloadJson, contains('серверный'));
      expect(await db.pendingQueue(), isEmpty);

      await db.retryQueueItem(id);
      expect(await db.pendingQueue(), hasLength(1));
      expect(await db.conflictQueue(), isEmpty);
    });

    test('applyServerAnswer сохраняет версию и не считается dirty', () async {
      await db.switchUser('user-a');
      await db.applyServerAnswer(
        localId: 'cl:item-1',
        inspectionChecklistId: 'cl',
        checklistItemId: 'item-1',
        status: 'pass',
        serverAnswerId: 'srv-1',
        serverUpdatedAt: DateTime.utc(2026, 12, 1),
      );
      final answer = await db.getAnswerByLocalId('cl:item-1');
      expect(answer, isNotNull);
      expect(answer!.dirty, isFalse);
      expect(answer.serverAnswerId, 'srv-1');
      expect(answer.serverUpdatedAt!.toUtc(), DateTime.utc(2026, 12, 1));
    });

    test('кэш вопросов привязан к пользователю и хранит время обновления',
        () async {
      await db.switchUser('user-a');
      await db.cacheQuestions('cl', '{"checklist_id":"cl","sections":[]}');
      final cached = await db.getCachedQuestion('cl');
      expect(cached, isNotNull);
      expect(cached!.updatedAt, isNotNull);

      await db.switchUser('user-b');
      expect(await db.getCachedQuestion('cl'), isNull);
    });

    test('миграция schema 1 -> 2 добавляет userId и serverUpdatedAt', () async {
      final executor = NativeDatabase.memory(setup: (raw) {
        raw.execute('CREATE TABLE cached_inspections (id TEXT PRIMARY KEY)');
        raw.execute('CREATE TABLE cached_checklists (id TEXT PRIMARY KEY)');
        raw.execute('CREATE TABLE cached_questions (checklistId TEXT)');
        raw.execute('CREATE TABLE local_answers (localId TEXT PRIMARY KEY)');
        raw.execute('CREATE TABLE local_photos (localId TEXT PRIMARY KEY)');
        raw.execute('CREATE TABLE sync_queue (id INTEGER PRIMARY KEY)');
        raw.execute('PRAGMA user_version = 1');
      });
      final old = AppDatabase.forTesting(executor);
      final columns = await old
          .customSelect("PRAGMA table_info('local_answers')")
          .get();
      final names = columns.map((r) => r.data['name']).toSet();
      expect(names, containsAll({'user_id', 'server_updated_at'}));

      final queueColumns =
          await old.customSelect("PRAGMA table_info('sync_queue')").get();
      expect(
        queueColumns.map((r) => r.data['name']),
        contains('user_id'),
      );
      await old.close();
    });
  });

  group('syncBackoff', () {
    test('растёт экспоненциально и ограничен 30 минутами', () {
      expect(syncBackoff(0), const Duration(seconds: 30));
      expect(syncBackoff(1), const Duration(seconds: 60));
      expect(syncBackoff(2), const Duration(seconds: 120));
      expect(syncBackoff(10), const Duration(seconds: 1800));
    });
  });
}
