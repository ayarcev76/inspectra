import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/data/local/app_database.dart';
import 'package:inspectra_mobile/data/local/template_questions.dart';
import 'package:inspectra_mobile/data/models/answer.dart';
import 'package:inspectra_mobile/data/models/checklist_question.dart';
import 'package:inspectra_mobile/data/models/inspection.dart';
import 'package:inspectra_mobile/data/models/photo.dart';
import 'package:inspectra_mobile/data/models/template.dart';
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

    test('schemaVersion равен 4', () {
      expect(db.schemaVersion, 4);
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

    test('миграция schema 1 -> 3 добавляет поля и новые таблицы', () async {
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
      final inspColumns =
          await old.customSelect("PRAGMA table_info('cached_inspections')").get();
      final inspNames = inspColumns.map((r) => r.data['name']).toSet();
      expect(inspNames, containsAll({'server_updated_at', 'is_deleted'}));
      final checklistColumns =
          await old.customSelect("PRAGMA table_info('cached_checklists')").get();
      expect(
        checklistColumns.map((r) => r.data['name']),
        containsAll({'template_id', 'server_updated_at', 'is_deleted'}),
      );
      final tables = await old
          .customSelect(
              "SELECT name FROM sqlite_master WHERE type='table'")
          .get();
      final tableNames = tables.map((r) => r.data['name']).toSet();
      expect(
        tableNames,
        containsAll({
          'cached_templates',
          'cached_template_sections',
          'cached_template_items',
          'cached_template_item_flags',
          'cached_template_item_refs',
          'cached_template_item_estimates',
          'cached_photos',
          'local_id_map',
          'sync_meta',
        }),
      );
      await old.close();
    });

    test('шаблоны кэшируются целиком и строят вопросы чек-листа', () async {
      await db.switchUser('user-a');
      await db.replaceTemplates([
        ChecklistTemplate(
          id: 'tpl-1',
          name: 'Рабочее место',
          typeCode: 'workspace',
          version: 2,
          serverUpdatedAt: DateTime.utc(2026, 12, 1),
          sections: [
            TemplateSection(
              id: 'sec-1',
              name: 'Раздел',
              orderIndex: 1,
              items: [
                TemplateItem(
                  id: 'item-1',
                  question: 'Вопрос?',
                  orderIndex: 0,
                  flags: ItemFlags(allowNa: true, photoRequiredYes: true),
                  normativeRefs: [
                    NormativeRef(
                      id: 'ref-1',
                      normativeDoc: 'ПОТ',
                      normativeClause: '1.1',
                    )
                  ],
                  timeEstimate: TimeEstimate(estimatedSeconds: 30, weight: 2),
                )
              ],
            )
          ],
        ),
      ]);

      final template = await db.findTemplateForChecklist(
        templateId: 'tpl-1',
        typeCode: 'workspace',
      );
      expect(template, isNotNull);
      expect(template!.name, 'Рабочее место');
      expect(template.sections.single.items.single.flags!.allowNa, isTrue);
      expect(template.sections.single.items.single.normativeRefs.single
          .normativeDoc, 'ПОТ');
      expect(template.sections.single.items.single.timeEstimate!.estimatedSeconds,
          30);

      final built = buildQuestionsFromTemplate(
        template: template,
        checklistId: 'cl-1',
        checklistName: template.name,
      );
      expect(built.sections.single.questions.single.itemId, 'item-1');
      expect(built.sections.single.questions.single.itemNumber, '1.1');
      expect(built.sections.single.questions.single.flags!.allowNa, isTrue);

      // Другой пользователь шаблонов не видит.
      await db.switchUser('user-b');
      expect(await db.allTemplates(), isEmpty);
    });

    test('зависимости шаблона сохраняются и попадают в вопросы', () async {
      await db.switchUser('user-a');
      await db.replaceTemplates([
        ChecklistTemplate(
          id: 'tpl-deps',
          name: 'Шаблон с зависимостью',
          typeCode: 'workspace',
          version: 1,
          sections: [
            TemplateSection(
              id: 'sec-1',
              name: 'Раздел',
              orderIndex: 1,
              items: [
                TemplateItem(id: 'main', question: 'Главный', orderIndex: 0),
                TemplateItem(id: 'dep', question: 'Зависимый', orderIndex: 1),
              ],
            ),
          ],
          dependencies: [
            ChecklistDependency(
              id: 'dep-1',
              triggerItemId: 'main',
              dependentItemId: 'dep',
              triggerStatus: 'pass',
              autoStatus: 'na',
              autoNaSubtype: 'no_data',
            ),
          ],
        ),
      ]);

      final template = await db.findTemplateForChecklist(typeCode: 'workspace');
      expect(template, isNotNull);
      expect(template!.dependencies, hasLength(1));
      expect(template.dependencies.first.triggerStatus, 'pass');

      final questions = buildQuestionsFromTemplate(
        template: template,
        checklistId: 'cl',
        checklistName: template.name,
      );
      expect(questions.dependencies, hasLength(1));
      expect(questions.dependencies.first.triggerItemId, 'main');

      final json = checklistQuestionsToJson(questions);
      final restored = ChecklistQuestions.fromJson(
        Map<String, dynamic>.from(json),
      );
      expect(restored.dependencies, hasLength(1));
      expect(restored.dependencies.first.autoNaSubtype, 'no_data');
    });

    test('applyServerInspection не затирает dirty-ответ и кэширует фото',
        () async {
      await db.switchUser('user-a');
      await db.replaceTemplates([
        ChecklistTemplate(
          id: 'tpl-1',
          name: 'Шаблон',
          typeCode: 'workspace',
          sections: [
            TemplateSection(
              id: 'sec-1',
              name: 'Раздел',
              orderIndex: 1,
              items: [
                TemplateItem(id: 'item-1', question: 'Q1', orderIndex: 0),
                TemplateItem(id: 'item-2', question: 'Q2', orderIndex: 1),
              ],
            )
          ],
        ),
      ]);

      // Локальная неотправленная правка по item-1.
      await db.upsertLocalAnswer(
        localId: 'cl-1:item-1',
        inspectionChecklistId: 'cl-1',
        checklistItemId: 'item-1',
        status: 'fail',
        comment: 'локально',
        dirty: true,
      );

      final serverInspection = Inspection(
        id: 'ins-1',
        inspectionNo: 'INS-1',
        enterpriseId: 'ent-1',
        primaryInspectorId: 'user-a',
        checklistTypes: const ['workspace'],
        status: 'in_progress',
        updatedAt: DateTime.utc(2026, 12, 2),
        checklists: [
          InspectionChecklist(
            id: 'cl-1',
            inspectionId: 'ins-1',
            checklistId: 'tpl-1',
            checklistTypeCode: 'workspace',
            status: 'in_progress',
            checklistName: 'Шаблон',
            answers: [
              InspectionItemAnswer(
                id: 'ans-srv-1',
                inspectionChecklistId: 'cl-1',
                checklistItemId: 'item-1',
                status: 'pass',
                updatedAt: DateTime.utc(2026, 12, 2, 10),
              ),
              InspectionItemAnswer(
                id: 'ans-srv-2',
                inspectionChecklistId: 'cl-1',
                checklistItemId: 'item-2',
                status: 'pass',
                updatedAt: DateTime.utc(2026, 12, 2, 10),
                photos: [
                  InspectionPhoto(
                    id: 'photo-1',
                    answerId: 'ans-srv-2',
                    fileUrl: 'photos/p1.jpg',
                    checksum: 'abc',
                    updatedAt: DateTime.utc(2026, 12, 2, 10),
                  )
                ],
              ),
            ],
          )
        ],
      );

      await db.applyServerInspection(serverInspection, fullSnapshot: true);

      final dirty = await db.getAnswerByLocalId('cl-1:item-1');
      expect(dirty!.dirty, isTrue);
      expect(dirty.status, 'fail');
      expect(dirty.comment, 'локально');

      final synced = await db.getAnswerByLocalId('cl-1:item-2');
      expect(synced!.dirty, isFalse);
      expect(synced.serverAnswerId, 'ans-srv-2');

      final cachedPhotos =
          await db.cachedPhotosForAnswer(answerId: 'ans-srv-2');
      expect(cachedPhotos, hasLength(1));
      expect(cachedPhotos.single.serverPhotoId, 'photo-1');
      expect(cachedPhotos.single.checksum, 'abc');

      final questions = await db.getCachedQuestion('cl-1');
      expect(questions, isNotNull);
      expect(questions!.payloadJson, contains('Q1'));

      final meta = await db.getSyncMeta();
      expect(meta, isNull);
      await db.setBootstrapMeta(syncVersion: 'v1', serverTime: 't1');
      expect(await db.isBootstrapped(), isTrue);
    });

    test('удаление tombstone-ответа и инспекции очищает локальные данные',
        () async {
      await db.switchUser('user-a');
      await db.upsertInspection(Inspection(
        id: 'ins-1',
        enterpriseId: 'ent-1',
        primaryInspectorId: 'user-a',
        status: 'in_progress',
        checklists: [
          InspectionChecklist(
            id: 'cl-1',
            inspectionId: 'ins-1',
            checklistTypeCode: 'workspace',
            status: 'in_progress',
          )
        ],
      ));
      await db.applyServerAnswer(
        localId: 'cl-1:item-1',
        inspectionChecklistId: 'cl-1',
        checklistItemId: 'item-1',
        status: 'pass',
        serverAnswerId: 'ans-1',
      );

      await db.deleteAnswerByTombstone(
        serverAnswerId: 'ans-1',
        checklistId: 'cl-1',
        checklistItemId: 'item-1',
      );
      expect(await db.getAnswerByLocalId('cl-1:item-1'), isNull);

      await db.deleteInspectionCascade('ins-1');
      expect(await db.getInspection('ins-1'), isNull);
      expect(await db.checklistsOf('ins-1'), isEmpty);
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
