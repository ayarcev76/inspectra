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
  TextColumn get primaryInspectorId => text()();
  TextColumn get status => text()();
  TextColumn get checklistTypesJson => text().withDefault(const Constant('[]'))();
  TextColumn get workplace => text().nullable()();
  TextColumn get source => text().nullable()();
  IntColumn get score => integer().nullable()();
  IntColumn get violationsCount => integer().nullable()();
  DateTimeColumn get startedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();

  /// `synced` — подтверждена сервером, `local` — создана офлайн и ждёт отправки.
  TextColumn get syncState => text().withDefault(const Constant('synced'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Чек-листы внутри инспекции (кэш).
class CachedChecklists extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant(''))();
  TextColumn get inspectionId => text()();
  TextColumn get checklistTypeCode => text()();
  TextColumn get checklistName => text().nullable()();
  TextColumn get status => text().nullable()();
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
