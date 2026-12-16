import 'package:drift/drift.dart';

/// Справочник организаций (кэш).
class CachedOrganizations extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Справочник предприятий (кэш).
class CachedEnterprises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get address => text().nullable()();
  TextColumn get organizationId => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Справочник подрядных организаций (кэш).
class CachedContractors extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get address => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Справочник подразделений (кэш).
class CachedDepartments extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get enterpriseId => text()();
  TextColumn get parentId => text().nullable()();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Типы чек-листов (кэш).
class CachedChecklistTypes extends Table {
  TextColumn get id => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Инспекции (кэш + локально созданные офлайн).
class CachedInspections extends Table {
  TextColumn get id => text()();
  /// Владелец локальной записи (ID пользователя) — изоляция данных.
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get inspectionNo => text().nullable()();
  TextColumn get enterpriseId => text()();
  TextColumn get departmentId => text().nullable()();
  /// Подрядная организация, выполняющая работы (NULL — без подрядчика).
  TextColumn get contractorOrganizationId => text().nullable()();
  TextColumn get primaryInspectorId => text()();
  TextColumn get status => text()();
  TextColumn get checklistTypesJson => text().withDefault(const Constant('[]'))();
  TextColumn get workPermitsJson => text().withDefault(const Constant('[]'))();
  TextColumn get workplace => text().nullable()();
  TextColumn get source => text().nullable()();
  IntColumn get score => integer().nullable()();
  IntColumn get violationsCount => integer().nullable()();
  DateTimeColumn get startedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();

  /// `synced` — подтверждена сервером, `local` — создана офлайн и ждёт отправки.
  TextColumn get syncState => text().withDefault(const Constant('synced'))();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Чек-листы внутри инспекции (кэш).
class CachedChecklists extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get inspectionId => text()();
  TextColumn get templateId => text().nullable()();
  TextColumn get checklistTypeCode => text()();
  TextColumn get checklistName => text().nullable()();
  TextColumn get status => text().nullable()();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Вопросы чек-листа (кэш — сырой JSON ответа API).
class CachedQuestions extends Table {
  TextColumn get checklistId => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {checklistId};
}

/// Локальные ответы на пункты (источник истины офлайн-режима).
class LocalAnswers extends Table {
  /// Локальный идентификатор (uuid). Он же `client_answer_id` для сервера.
  TextColumn get localId => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get inspectionChecklistId => text()();
  TextColumn get checklistItemId => text()();
  TextColumn get status => text()();
  TextColumn get naSubtype => text().nullable()();
  TextColumn get comment => text().nullable()();
  DateTimeColumn get answeredAt => dateTime().nullable()();

  /// ID ответа на сервере (после синхронизации).
  TextColumn get serverAnswerId => text().nullable()();
  BoolColumn get isOffline => boolean().withDefault(const Constant(false))();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  /// `true` — есть несинхронизированные изменения.
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  /// `true` — ответ установлен автоматически по зависимости пунктов.
  BoolColumn get isAuto => boolean().withDefault(const Constant(false))();

  /// Время последней правки ответа на устройстве (UTC) — уходит на сервер
  /// как `client_updated_at`.
  DateTimeColumn get updatedAt => dateTime()();

  /// Известная версия серверного ответа (`updated_at`) — база для
  /// оптимистической блокировки при синхронизации.
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Локальные фото, привязанные к локальному ответу.
class LocalPhotos extends Table {
  TextColumn get localId => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();

  /// Локальный ID ответа (LocalAnswers.localId).
  TextColumn get answerLocalId => text()();
  TextColumn get localPath => text()();
  TextColumn get mimeType => text().nullable()();
  IntColumn get fileSize => integer().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  BoolColumn get uploaded => boolean().withDefault(const Constant(false))();
  TextColumn get serverPhotoId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Шаблоны чек-листов целиком (для офлайн-создания инспекций и вопросов).
class CachedTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get typeCode => text()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get enterpriseId => text().nullable()();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Разделы шаблонов чек-листов.
class CachedTemplateSections extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get templateId => text()();
  TextColumn get name => text()();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  TextColumn get description => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Пункты шаблонов чек-листов.
class CachedTemplateItems extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get templateId => text()();
  TextColumn get sectionId => text()();
  TextColumn get question => text()();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  TextColumn get category => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Флаги пунктов шаблонов.
class CachedTemplateItemFlags extends Table {
  TextColumn get itemId => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  BoolColumn get stopWork => boolean().withDefault(const Constant(false))();
  BoolColumn get grossViolation => boolean().withDefault(const Constant(false))();
  TextColumn get safetyRuleId => text().nullable()();
  BoolColumn get photoRequiredYes => boolean().withDefault(const Constant(false))();
  BoolColumn get photoRequiredNo => boolean().withDefault(const Constant(false))();
  BoolColumn get allowNa => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {itemId};
}

/// Нормативные ссылки пунктов шаблонов.
class CachedTemplateItemRefs extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get itemId => text()();
  TextColumn get normativeDoc => text().nullable()();
  TextColumn get normativeClause => text().nullable()();
  TextColumn get normativeText => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Оценки времени выполнения пунктов шаблонов.
class CachedTemplateItemEstimates extends Table {
  TextColumn get itemId => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  IntColumn get estimatedSeconds => integer().withDefault(const Constant(15))();
  RealColumn get weight => real().withDefault(const Constant(1.0))();

  @override
  Set<Column> get primaryKey => {itemId};
}

/// Зависимости пунктов шаблонов (автоответы).
class CachedTemplateDependencies extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get templateId => text()();
  TextColumn get triggerItemId => text()();
  TextColumn get dependentItemId => text()();
  TextColumn get triggerStatus => text().withDefault(const Constant('fail'))();
  TextColumn get autoStatus => text()();
  TextColumn get autoNaSubtype => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Кэш серверных фото (метаданные + путь к скачанному файлу).
class CachedPhotos extends Table {
  TextColumn get serverPhotoId => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get answerId => text()();
  TextColumn get answerLocalId => text().nullable()();
  TextColumn get localPath => text().nullable()();
  TextColumn get thumbnailPath => text().nullable()();
  IntColumn get fileSize => integer().nullable()();
  TextColumn get mimeType => text().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get checksum => text().nullable()();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  DateTimeColumn get downloadedAt => dateTime().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {serverPhotoId};
}

/// Соответствие локальных временных ID серверным.
class LocalIdMap extends Table {
  TextColumn get localId => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get entityType => text()();
  TextColumn get serverId => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Метаданные синхронизации пользователя.
class SyncMeta extends Table {
  TextColumn get userId => text()();
  DateTimeColumn get lastSyncAt => dateTime().nullable()();
  TextColumn get lastServerVersion => text().nullable()();
  TextColumn get serverTime => text().nullable()();
  DateTimeColumn get bootstrapCompletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {userId};
}

/// Очередь офлайн-синхронизации (с экспоненциальной задержкой и ретраями).
class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text().withDefault(const Constant(''))();

  /// Тип сущности: `answer`, `photo`, `inspection`.
  TextColumn get entityType => text()();

  /// Идентификатор сущности (локальный или серверный).
  TextColumn get entityId => text()();

  /// Операция: `create`, `update`, `upload`.
  TextColumn get operation => text()();

  /// Сериализованные данные для отправки.
  TextColumn get payloadJson => text().withDefault(const Constant('{}'))();

  /// `pending` | `in_progress` | `done` | `failed` | `conflict`.
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}
