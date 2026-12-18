import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../core/network/connectivity_service.dart';
import '../../data/local/app_database.dart';
import '../../data/models/checklist_type.dart';
import '../../data/models/inspection.dart';
import '../../data/models/organization.dart';
import '../../data/models/template.dart';
import '../../data/remote/mobile_api.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../data/repositories/media_repository.dart';
import '../../data/repositories/organizations_repository.dart';
import '../photos/photo_cache_service.dart';

/// Максимальное число автоматических попыток перед переходом в `failed`.
const int maxSyncRetries = 5;

/// Экспоненциальная задержка перед следующей попыткой синхронизации.
Duration syncBackoff(int retryCount) {
  final seconds = math.min(30 * math.pow(2, retryCount).toInt(), 1800);
  return Duration(seconds: seconds);
}

/// Прогресс первичной загрузки данных для офлайн-режима.
typedef BootstrapProgressCallback = void Function(String stage, double progress);

/// Результат одного прохода синхронизации.
class SyncResult {
  const SyncResult({
    this.pushedAnswers = 0,
    this.failedAnswers = 0,
    this.uploadedPhotos = 0,
    this.conflictAnswers = 0,
    this.processedActions = 0,
  });

  final int pushedAnswers;
  final int failedAnswers;
  final int uploadedPhotos;
  final int conflictAnswers;
  final int processedActions;

  bool get hasWork =>
      pushedAnswers > 0 ||
      failedAnswers > 0 ||
      uploadedPhotos > 0 ||
      conflictAnswers > 0 ||
      processedActions > 0;
}

/// Движок офлайн-синхронизации.
///
/// Синхронизация запускается ТОЛЬКО по явному запросу пользователя (кнопки
/// «Создать инспекцию», «Начать инспекцию», «Завершить инспекцию») либо при
/// восстановлении связи, если такой запрос был отложен. Все изменения до этого
/// хранятся локально в очереди [SyncQueue].
class SyncService extends ChangeNotifier {
  SyncService({
    required AppDatabase db,
    required InspectionsRepository inspections,
    required MediaRepository media,
    OrganizationsRepository? organizations,
    ConnectivityService? connectivity,
    MobileApi? mobileApi,
    PhotoCacheService? photoCache,
  })  : _db = db,
        _inspections = inspections,
        _media = media,
        _organizations = organizations,
        _connectivity = connectivity,
        _mobileApi = mobileApi,
        _photoCache = photoCache;

  final AppDatabase _db;
  final InspectionsRepository _inspections;
  final MediaRepository _media;
  final OrganizationsRepository? _organizations;
  final ConnectivityService? _connectivity;
  final MobileApi? _mobileApi;
  final PhotoCacheService? _photoCache;

  bool _running = false;
  bool get running => _running;

  /// Последняя ошибка синхронизации для отображения в UI.
  String? _lastError;
  String? get lastError => _lastError;

  static const Duration _circuitBaseCooldown = Duration(seconds: 30);
  static const Duration _circuitMaxCooldown = Duration(minutes: 5);

  DateTime? _circuitOpenUntil;
  int _consecutiveNetworkFailures = 0;
  bool _networkFailureInRun = false;

  DateTime? _nextAutoSyncAt;
  int _autoSyncFailures = 0;

  bool _circuitOpenNow() =>
      _circuitOpenUntil != null && DateTime.now().isBefore(_circuitOpenUntil!);

  /// Открыт ли предохранитель после сетевых ошибок.
  bool get circuitOpen => _circuitOpenNow();

  /// Сбросить предохранитель (сервер подтверждён доступным).
  void resetCircuitBreaker() {
    _circuitOpenUntil = null;
    _consecutiveNetworkFailures = 0;
  }

  void _openCircuitBreaker() {
    _consecutiveNetworkFailures++;
    final multiplier = math.pow(2, _consecutiveNetworkFailures - 1).toInt();
    final seconds = (_circuitBaseCooldown.inSeconds * multiplier)
        .clamp(_circuitBaseCooldown.inSeconds, _circuitMaxCooldown.inSeconds);
    _circuitOpenUntil = DateTime.now().add(Duration(seconds: seconds));
    _connectivity?.markServerUnreachable();
  }

  bool _isNetworkFailure(Object error) =>
      error is ApiException && error.isNetworkError;

  /// Завершена ли первичная загрузка данных для текущего пользователя.
  Future<bool> isBootstrapped() => _db.isBootstrapped();

  /// Есть ли локальные данные для работы без первичной загрузки.
  Future<bool> hasLocalData() => _db.hasLocalData();

  // ── Bootstrap (полная загрузка после входа) ─────────────────────────

  Future<void> bootstrap({
    BootstrapProgressCallback? onProgress,
  }) async {
    final api = _mobileApi;
    if (api == null) {
      throw StateError('Сервис мобильной синхронизации не настроен');
    }
    _lastError = null;
    onProgress?.call('Профиль и справочники…', 0.05);
    final payload = await api.bootstrap();
    onProgress?.call('Сохранение данных…', 0.4);
    await _applyBootstrapPayload(payload);
    onProgress?.call('Загрузка фото…', 0.75);
    final photoResult = await _photoCache?.downloadMissingWithReport(
      onProgress: (done, total) {
        final fraction =
            total > 0 ? 0.75 + 0.25 * (done / total) : 1.0;
        onProgress?.call('Загрузка фото ($done из $total)…', fraction);
      },
    );
    if (photoResult != null && photoResult.hasFailures) {
      _lastError =
          'Не удалось загрузить фото: ${photoResult.failed} из ${photoResult.total}';
    } else {
      // Маркер завершённого bootstrap ставится только после загрузки фото,
      // чтобы обрыв на этом этапе не считался успешным завершением.
      await _db.markBootstrapCompleted();
    }
    onProgress?.call('Готово', 1.0);
  }

  Future<void> _applyBootstrapPayload(Map<String, dynamic> payload) async {
    final orgs = _parseList(payload['organizations'])
        .map((e) => Organization.fromJson(e))
        .toList();
    final enterprises = _parseList(payload['enterprises'])
        .map((e) => Enterprise.fromJson(e))
        .toList();
    final departments = _parseList(payload['departments'])
        .map((e) => SubDepartment.fromJson(e))
        .toList();
    final contractors = _parseList(payload['contractors'])
        .map((e) => ContractorOrganization.fromJson(e))
        .toList();
    final types = _parseList(payload['checklist_types'])
        .map((e) => ChecklistType.fromJson(e))
        .toList();
    final templates = _parseList(payload['templates'])
        .map((e) => ChecklistTemplate.fromJson(e))
        .toList();
    final inspections = _parseList(payload['inspections'])
        .map((e) => Inspection.fromJson(e))
        .toList();
    final photos = _parseList(payload['photos']);
    final serverInspectionIds = inspections.map((e) => e.id).toSet();
    final serverPhotoIds = <String>{
      ...photos.map((p) => p['id'].toString()),
      for (final insp in inspections)
        for (final cl in insp.checklists)
          for (final ans in cl.answers)
            for (final photo in ans.photos) photo.id,
    };

    await _db.transactionWithDeferredDeletes(() async {
      await _db.clearReferenceData();
      await _db.upsertOrganizations(orgs);
      await _db.upsertEnterprises(enterprises);
      await _db.upsertDepartments(departments);
      await _db.upsertContractors(contractors);
      await _db.upsertChecklistTypes(types);
      await _db.replaceTemplates(templates);

      for (final insp in inspections) {
        await _db.applyServerInspection(insp, fullSnapshot: true);
      }

      // Удаляем ранее синхронизированные инспекции, которых больше нет
      // на сервере (локально созданные не трогаем).
      final localInspections = await _db.allInspections();
      for (final local in localInspections) {
        if (local.syncState == 'synced' &&
            !serverInspectionIds.contains(local.id)) {
          await _db.deleteInspectionCascade(local.id);
        }
      }

      for (final raw in photos) {
        await _upsertPhotoMetadata(raw);
      }
      final cachedPhotos = await _db.allCachedPhotos();
      for (final photo in cachedPhotos) {
        if (!serverPhotoIds.contains(photo.serverPhotoId)) {
          await _db.deleteCachedPhoto(photo.serverPhotoId);
        }
      }

      await _db.setLastSyncMeta(
        syncVersion: (payload['sync_version'] ?? '').toString(),
        serverTime: payload['server_time']?.toString(),
      );
    });
  }

  // ── Delta sync (pull изменений с сервера) ───────────────────────────

  Future<void> pullDelta({String? inspectionId}) async {
    final api = _mobileApi;
    if (api == null) return;
    final meta = await _db.getSyncMeta();
    final since = meta?.lastServerVersion ??
        meta?.lastSyncAt?.toUtc().toIso8601String();
    final payload = await api.sync(since: since, inspectionId: inspectionId);
    await _applyDeltaPayload(payload);
    final photoResult = await _photoCache?.downloadMissingWithReport(
      onPhotoError: (_, error) {
        if (_isNetworkFailure(error)) _networkFailureInRun = true;
      },
    );
    if (photoResult != null && photoResult.hasFailures) {
      _lastError =
          'Не удалось скачать фото: ${photoResult.failed} из ${photoResult.total}';
    }
  }

  Future<void> _applyDeltaPayload(Map<String, dynamic> payload) async {
    final orgs = _parseList(payload['organizations'])
        .map((e) => Organization.fromJson(e))
        .toList();
    final enterprises = _parseList(payload['enterprises'])
        .map((e) => Enterprise.fromJson(e))
        .toList();
    final departments = _parseList(payload['departments'])
        .map((e) => SubDepartment.fromJson(e))
        .toList();
    final contractors = _parseList(payload['contractors'])
        .map((e) => ContractorOrganization.fromJson(e))
        .toList();
    final types = _parseList(payload['checklist_types'])
        .map((e) => ChecklistType.fromJson(e))
        .toList();
    final templates = _parseList(payload['templates'])
        .map((e) => ChecklistTemplate.fromJson(e))
        .toList();
    final inspections = _parseList(payload['inspections'])
        .map((e) => Inspection.fromJson(e))
        .toList();
    final photos = _parseList(payload['photos']);
    final deleted = payload['deleted'] is Map
        ? Map<String, dynamic>.from(payload['deleted'] as Map)
        : const <String, dynamic>{};

    await _db.transactionWithDeferredDeletes(() async {
      if (orgs.isNotEmpty) await _db.upsertOrganizations(orgs);
      if (enterprises.isNotEmpty) await _db.upsertEnterprises(enterprises);
      if (departments.isNotEmpty) await _db.upsertDepartments(departments);
      if (payload.containsKey('contractors')) {
        await _db.clearContractors();
        if (contractors.isNotEmpty) {
          await _db.upsertContractors(contractors);
        }
      }
      if (types.isNotEmpty) await _db.upsertChecklistTypes(types);
      if (templates.isNotEmpty) await _db.upsertTemplates(templates);

      for (final id in _parseStrings(deleted['templates'])) {
        await _db.deleteTemplate(id);
      }

      for (final insp in inspections) {
        final localBefore = await _db.getInspection(insp.id);
        final preserveLocal = localBefore != null &&
            ((await _db.hasActiveInspectionAction(insp.id)) ||
                localBefore.syncState == 'local');
        await _db.applyServerInspection(insp, fullSnapshot: false);
        if (preserveLocal) {
          await _db.restoreInspectionLocalState(
            insp.id,
            status: localBefore.status,
            startedAt: localBefore.startedAt,
            completedAt: localBefore.completedAt,
            syncState: 'local',
          );
        }
      }

      for (final id in _parseStrings(deleted['inspections'])) {
        await _db.deleteInspectionCascade(id);
      }
      for (final id in _parseStrings(deleted['checklists'])) {
        await _db.deleteChecklistCascade(id);
      }
      for (final raw in _parseList(deleted['answers'])) {
        await _db.deleteAnswerByTombstone(
          serverAnswerId: raw['id']?.toString(),
          checklistId: raw['inspection_checklist_id']?.toString(),
          checklistItemId: raw['checklist_item_id']?.toString(),
          clientAnswerId: raw['client_answer_id']?.toString(),
        );
      }
      for (final raw in _parseList(deleted['photos'])) {
        final id = raw['id']?.toString();
        if (id != null && id.isNotEmpty) {
          await _db.deleteCachedPhoto(id);
        }
      }

      for (final raw in photos) {
        await _upsertPhotoMetadata(raw);
      }

      await _db.setLastSyncMeta(
        syncVersion: (payload['sync_version'] ?? '').toString(),
        serverTime: payload['server_time']?.toString(),
      );
    });
  }

  Future<void> _upsertPhotoMetadata(Map<String, dynamic> raw) async {
    final id = raw['id']?.toString();
    final answerId = raw['answer_id']?.toString();
    if (id == null || id.isEmpty || answerId == null) return;
    final answer = await _db.getAnswerByServerId(answerId);
    await _db.upsertCachedPhoto(
      serverPhotoId: id,
      answerId: answerId,
      answerLocalId: answer?.localId,
      fileSize: (raw['file_size'] as num?)?.toInt(),
      mimeType: raw['mime_type']?.toString(),
      latitude: (raw['latitude'] as num?)?.toDouble(),
      longitude: (raw['longitude'] as num?)?.toDouble(),
      checksum: raw['checksum']?.toString(),
      serverUpdatedAt: raw['updated_at'] != null
          ? DateTime.tryParse(raw['updated_at'].toString())
          : null,
    );
  }

  List<Map<String, dynamic>> _parseList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  List<String> _parseStrings(dynamic value) {
    if (value is! List) return const [];
    return value.map((e) => e.toString()).toList();
  }

  // ── Явная синхронизация ─────────────────────────────────────────────

  /// Запросить синхронизацию (нажатие кнопки создания/начала/завершения).
  ///
  /// Если связи нет — запрос сохраняется в БД и будет выполнен при появлении
  /// связи ([onConnectivityRestored]) с актуальными локальными данными.
  Future<SyncResult> requestSync() async {
    await _db.enqueueSyncRequest();
    if (_connectivity?.online == false || _circuitOpenNow()) {
      return const SyncResult();
    }
    // Явное действие пользователя: снимаем накопленный backoff и пробуем
    // повторить ранее отложенные операции.
    _autoSyncFailures = 0;
    _nextAutoSyncAt = null;
    await _db.resetQueueForRetry();
    return runOnce();
  }

  /// Вызывается при появлении связи/сервера и при запуске приложения:
  /// выполняет отложенную синхронизацию при наличии запроса или pending-работы.
  Future<void> onConnectivityRestored() async {
    if (_connectivity?.online == false) return;
    resetCircuitBreaker();
    _autoSyncFailures = 0;
    _nextAutoSyncAt = null;
    if (!await _hasPendingOrUnsyncedWork()) return;
    await _db.resetQueueForRetry();
    await runOnce();
  }

  /// Периодическая автосинхронизация при наличии сети и несинхронизированных
  /// данных (в том числе локальных инспекций со статусом «Ожидает синхронизации»).
  Future<void> autoSyncIfPending() async {
    if (_connectivity?.online == false || _running) return;
    if (_circuitOpenNow()) return;
    final now = DateTime.now();
    if (_nextAutoSyncAt != null && now.isBefore(_nextAutoSyncAt!)) return;
    if (!await _hasPendingOrUnsyncedWork()) {
      _autoSyncFailures = 0;
      _nextAutoSyncAt = null;
      return;
    }
    await _db.resetQueueForRetry();
    await runOnce();
    if (await _hasPendingOrUnsyncedWork()) {
      _autoSyncFailures++;
      _nextAutoSyncAt = DateTime.now().add(syncBackoff(_autoSyncFailures - 1));
    } else {
      _autoSyncFailures = 0;
      _nextAutoSyncAt = null;
    }
  }

  Future<bool> _hasPendingOrUnsyncedWork() async {
    if (await _db.hasPendingSyncRequest()) return true;
    if (await _db.hasPendingWork()) return true;
    if ((await _db.failedQueue()).isNotEmpty) return true;
    if ((await _db.dirtyAnswers()).isNotEmpty) return true;
    if ((await _db.unsyncedPhotos()).isNotEmpty) return true;
    final inspections = await _db.allInspections();
    return inspections.any((i) => i.syncState == 'local');
  }

  /// Поставить в очередь смену статуса инспекции (start/complete), чтобы она
  /// выполнилась синхронно с данными или была отложена до появления связи.
  Future<void> enqueueInspectionAction(
    String inspectionId,
    String action,
  ) {
    return _db.enqueueReplace(
      entityType: 'inspection',
      entityId: '$inspectionId:$action',
      operation: action,
      payloadJson: jsonEncode({'inspection_id': inspectionId}),
    );
  }

  Future<SyncResult> runOnce() async {
    if (_running) return const SyncResult();
    _running = true;
    _lastError = null;
    _networkFailureInRun = false;
    var pushed = 0;
    var failed = 0;
    var uploaded = 0;
    var conflicts = 0;
    var actions = 0;
    var pullFailed = false;
    try {
      await _ensureDirtyQueued();
      final queue = await _db.pendingQueue(limit: 500);
      // Порядок: создание инспекции → start → ответы → фото → complete.
      // Маркер sync_request обрабатывается отдельно в конце.
      final ordered = [
        ...queue.where((q) => q.entityType == 'contractor'),
        ...queue.where((q) =>
            q.entityType == 'inspection' && q.operation == 'create'),
        ...queue.where((q) =>
            q.entityType == 'inspection' && q.operation == 'start'),
        ...queue.where((q) => q.entityType == 'answer'),
        ...queue.where((q) => q.entityType == 'photo'),
        ...queue.where((q) =>
            q.entityType == 'inspection' && q.operation == 'complete'),
        ...queue.where((q) =>
            q.entityType != 'answer' &&
            q.entityType != 'photo' &&
            q.entityType != 'inspection' &&
            q.entityType != 'contractor' &&
            q.entityType != 'sync_request'),
      ];
      for (final item in ordered) {
        if (item.entityType == 'answer') {
          final r = await _processAnswer(item);
          pushed += r.$1;
          failed += r.$2;
          conflicts += r.$3;
        } else if (item.entityType == 'photo') {
          final r = await _processPhoto(item);
          uploaded += r.$1;
          failed += r.$2;
        } else if (item.entityType == 'inspection') {
          final r = await _processInspection(item);
          actions += r.$1;
          failed += r.$2;
        } else if (item.entityType == 'contractor') {
          final r = await _processContractor(item);
          actions += r.$1;
          failed += r.$2;
        } else {
          await _db.markQueueDone(item.id);
        }
      }

      // После отправки очереди подтягиваем изменения с сервера.
      if (_mobileApi != null && _connectivity?.online != false) {
        try {
          await pullDelta();
        } catch (e) {
          pullFailed = true;
          _lastError = e.toString();
          if (_isNetworkFailure(e)) _networkFailureInRun = true;
        }
      }

      if (_networkFailureInRun) {
        _openCircuitBreaker();
      } else {
        resetCircuitBreaker();
      }

      // Маркер завершён, когда не осталось отложенных операций и pull
      // не завершился сетевой ошибкой.
      if (await _db.hasPendingWork() || pullFailed) {
        // Оставляем запрос активным.
      } else {
        await _db.markSyncRequestsDone();
      }
    } finally {
      _running = false;
      notifyListeners();
    }
    return SyncResult(
      pushedAnswers: pushed,
      failedAnswers: failed,
      uploadedPhotos: uploaded,
      conflictAnswers: conflicts,
      processedActions: actions,
    );
  }

  /// Ответы/фото, сохранённые до появления очереди, и локальные инспекции,
  /// ещё не отправленные на сервер, один раз ставим в очередь.
  Future<void> _ensureDirtyQueued() async {
    final dirty = await _db.dirtyAnswers();
    for (final answer in dirty) {
      if (!await _db.hasActiveQueueItem('answer', answer.localId)) {
        await _db.enqueueAnswerUpsert(answer.localId);
      }
    }
    final unsyncedPhotos = await _db.unsyncedPhotos();
    for (final photo in unsyncedPhotos) {
      if (!await _db.hasActiveQueueItem('photo', photo.localId)) {
        await _db.enqueuePhotoUpload(photo.localId);
      }
    }
    final inspections = await _db.allInspections();
    for (final inspection in inspections) {
      if (inspection.syncState == 'local') {
        final entityId = '${inspection.id}:create';
        final mapped = await _db.lookupServerId(inspection.id);
        if ((mapped == null || mapped.isEmpty) &&
            !await _db.hasActiveQueueItem('inspection', entityId)) {
          await _db.enqueueReplace(
            entityType: 'inspection',
            entityId: entityId,
            operation: 'create',
            payloadJson: jsonEncode({'inspection_id': inspection.id}),
          );
        }
      }
    }
  }

  Future<(int processed, int failed)> _processContractor(
      SyncQueueData item) async {
    if (item.operation != 'create') {
      await _db.markQueueDone(item.id);
      return (1, 0);
    }
    final localId = item.entityId;
    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(item.payloadJson);
      if (decoded is Map) {
        data = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // Повреждённый payload обработаем как ошибку ниже.
    }
    final name = (data['name'] ?? '').toString().trim();
    if (name.isEmpty) {
      _lastError = 'Не указано название подрядной организации';
      await _retryOrFail(
        item,
        StateError('Укажите название подрядной организации'),
      );
      return (0, 1);
    }
    final organizations = _organizations;
    if (organizations == null) {
      _lastError = 'Сервис справочников не настроен';
      await _retryOrFail(item, StateError(_lastError!));
      return (0, 1);
    }
    try {
      ContractorOrganization? server;
      try {
        server = await organizations.createContractorOnServer(
          name: name,
          address: data['address']?.toString(),
          inn: data['inn']?.toString(),
          responsiblePerson: data['responsible_person']?.toString(),
          phone: data['phone']?.toString(),
          email: data['email']?.toString(),
        );
      } on ApiException catch (e) {
        if (e.statusCode == 409) {
          // Такая организация уже есть на сервере — связываем по названию.
          final list = await organizations.getContractors(
            forceRefresh: true,
            allowNetwork: true,
          );
          final lower = name.toLowerCase();
          for (final c in list) {
            if (c.name.trim().toLowerCase() == lower) {
              server = c;
              break;
            }
          }
          if (server == null) rethrow;
        } else {
          rethrow;
        }
      }
      await _db.remapContractorId(localId: localId, contractor: server);
      await _db.markQueueDone(item.id);
      return (1, 0);
    } on ApiException catch (e) {
      _lastError = e.message;
      await _retryOrFail(item, e);
      return (0, 1);
    } catch (e) {
      _lastError = e.toString();
      await _retryOrFail(item, e);
      return (0, 1);
    }
  }

  Future<(int pushed, int failed, int conflicts)> _processAnswer(
      SyncQueueData item) async {
    if (item.operation == 'delete') {
      return _processAnswerDelete(item);
    }
    final answer = await _db.getAnswerByLocalId(item.entityId);
    if (answer == null) {
      await _db.markQueueDone(item.id);
      return (0, 0, 0);
    }
    final force = _payloadHasFlag(item.payloadJson, 'force');
    final payload = <String, dynamic>{
      'checklist_item_id': answer.checklistItemId,
      'status': answer.status,
      'na_subtype': answer.naSubtype,
      'comment': answer.comment,
      'is_offline': true,
      'is_auto': answer.isAuto,
      'client_answer_id': answer.localId,
      'client_updated_at': answer.updatedAt.toUtc().toIso8601String(),
      if (answer.serverUpdatedAt != null)
        'base_updated_at': answer.serverUpdatedAt!.toUtc().toIso8601String(),
      if (force) 'force': true,
    };
    try {
      final response =
          await _inspections.saveAnswers(answer.inspectionChecklistId, [payload]);
      final serverId = response.answerIds[answer.checklistItemId] ?? '';
      final serverUpdatedAt =
          response.answerUpdatedAt[answer.checklistItemId] ??
              DateTime.now().toUtc();
      await _db.markAnswerSynced(
        answer.localId,
        serverId,
        serverUpdatedAt: serverUpdatedAt,
        status: answer.status,
        naSubtype: answer.naSubtype,
        comment: answer.comment,
      );
      await _db.markQueueDone(item.id);
      return (1, 0, 0);
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        final conflicts = e.details?['conflicts'];
        Map<String, dynamic>? conflict;
        if (conflicts is List && conflicts.isNotEmpty) {
          conflict = Map<String, dynamic>.from(conflicts.first as Map);
        }
        await _db.markQueueConflict(
          item.id,
          jsonEncode({
            'server': conflict?['server'],
            'client': conflict?['client'],
          }),
          e.message,
        );
        return (0, 0, 1);
      }
      _lastError = e.message;
      await _retryOrFail(item, e);
      return (0, 1, 0);
    } catch (e) {
      _lastError = e.toString();
      await _retryOrFail(item, e);
      return (0, 1, 0);
    }
  }

  Future<(int pushed, int failed, int conflicts)> _processAnswerDelete(
      SyncQueueData item) async {
    try {
      final payload =
          Map<String, dynamic>.from(jsonDecode(item.payloadJson) as Map);
      final checklistId = payload['checklist_id']?.toString() ?? '';
      final itemId = payload['checklist_item_id']?.toString() ?? '';
      if (itemId.isNotEmpty && checklistId.isNotEmpty) {
        try {
          await _inspections.deleteAnswer(checklistId, itemId);
        } on ApiException catch (e) {
          // Ответ уже удалён на сервере — считаем операцию выполненной.
          if (e.statusCode != 404) rethrow;
        }
      }
      await _db.markQueueDone(item.id);
      return (1, 0, 0);
    } catch (e) {
      _lastError = e.toString();
      await _retryOrFail(item, e);
      return (0, 1, 0);
    }
  }

  Future<(int uploaded, int failed)> _processPhoto(SyncQueueData item) async {
    if (item.operation == 'delete') {
      return _processPhotoDelete(item);
    }
    final photo = await _db.getLocalPhoto(item.entityId);
    if (photo == null) {
      await _db.markQueueDone(item.id);
      return (0, 0);
    }
    final answer = await _db.getAnswerByLocalId(photo.answerLocalId);
    final serverAnswerId = answer?.serverAnswerId;
    if (serverAnswerId == null || serverAnswerId.isEmpty) {
      // Ответ ещё не получил серверный ID — переносим попытку без штрафа.
      await _db.markQueueFailed(
        item.id,
        'Ожидает синхронизации ответа',
        item.retryCount,
        DateTime.now().toUtc().add(const Duration(seconds: 30)),
      );
      return (0, 0);
    }
    try {
      final uploadedPhoto = await _media.upload(
        answerId: serverAnswerId,
        filePath: photo.localPath,
        mimeType: photo.mimeType,
        latitude: photo.latitude,
        longitude: photo.longitude,
      );
      await _db.markPhotoUploaded(photo.localId, uploadedPhoto.id);
      await _db.upsertCachedPhoto(
        serverPhotoId: uploadedPhoto.id,
        answerId: serverAnswerId,
        answerLocalId: photo.answerLocalId,
        fileSize: photo.fileSize ?? uploadedPhoto.fileSize,
        mimeType: photo.mimeType ?? uploadedPhoto.mimeType,
        latitude: photo.latitude,
        longitude: photo.longitude,
        checksum: uploadedPhoto.checksum,
        serverUpdatedAt: uploadedPhoto.updatedAt,
      );
      await _db.setCachedPhotoLocalPath(
        uploadedPhoto.id,
        photo.localPath,
        thumbnailPath: photo.localPath,
      );
      await _db.markQueueDone(item.id);
      return (1, 0);
    } catch (e) {
      _lastError = e.toString();
      await _retryOrFail(item, e);
      return (0, 1);
    }
  }

  Future<(int uploaded, int failed)> _processPhotoDelete(
      SyncQueueData item) async {
    final serverPhotoId = item.entityId;
    try {
      if (serverPhotoId.isNotEmpty) {
        try {
          await _media.delete(serverPhotoId);
        } on ApiException catch (e) {
          if (e.statusCode != 404) rethrow;
        }
      }
      await _db.deleteCachedPhoto(serverPhotoId);
      await _db.markQueueDone(item.id);
      return (1, 0);
    } catch (e) {
      _lastError = e.toString();
      await _retryOrFail(item, e);
      return (0, 1);
    }
  }

  Future<(int processed, int failed)> _processInspection(
      SyncQueueData item) async {
    var inspectionId = '';
    CachedInspection? localBefore;
    try {
      if (item.payloadJson.isNotEmpty && item.payloadJson != '{}') {
        final data =
            Map<String, dynamic>.from(jsonDecode(item.payloadJson) as Map);
        inspectionId = data['inspection_id']?.toString() ?? '';
      }
      if (inspectionId.isEmpty) {
        inspectionId = item.entityId.split(':').first;
      }
      if (inspectionId.isEmpty) {
        await _db.markQueueDone(item.id);
        return (0, 0);
      }

      if (item.operation == 'create') {
        return _processInspectionCreate(item, inspectionId);
      }

      final mapped = await _db.lookupServerId(inspectionId);
      if (mapped != null && mapped.isNotEmpty) {
        inspectionId = mapped;
      }

      localBefore = await _db.getInspection(inspectionId);
      Inspection? serverResult;
      if (item.operation == 'start') {
        serverResult = await _inspections.startInspection(inspectionId);
      } else if (item.operation == 'complete') {
        serverResult = await _inspections.completeInspection(inspectionId);
      }
      if (localBefore != null &&
          localBefore.status == 'completed' &&
          serverResult != null &&
          serverResult.status != 'completed') {
        // Пользователь уже завершил инспекцию офлайн: промежуточный ответ
        // start не должен возвращать локальный статус «В работе».
        await _db.restoreInspectionLocalState(
          inspectionId,
          status: localBefore.status,
          startedAt: localBefore.startedAt,
          completedAt: localBefore.completedAt,
          syncState: 'local',
        );
      }
      await _db.markQueueDone(item.id);
      return (1, 0);
    } on ApiException catch (e) {
      // Операция могла уже примениться ранее — проверяем фактический статус.
      if (e.statusCode == 400 ||
          e.statusCode == 409 ||
          e.statusCode == 404) {
        try {
          final fresh = await _inspections.getInspection(
            inspectionId,
            forceRefresh: true,
          );
          final alreadyDone = item.operation == 'start'
              ? fresh.status != 'draft'
              : (fresh.status == 'completed' || fresh.status == 'submitted');
          if (alreadyDone) {
            await _db.markQueueDone(item.id);
            return (1, 0);
          }
        } catch (_) {
          // Не удалось проверить — обработаем ошибку ниже.
        }
        if (localBefore != null) {
          // Оставляем оптимистичный локальный статус (например, «Завершена»)
          // до успешной синхронизации, чтобы кнопка завершения не возвращалась.
          await _db.restoreInspectionLocalState(
            inspectionId,
            status: localBefore.status,
            startedAt: localBefore.startedAt,
            completedAt: localBefore.completedAt,
            syncState: 'local',
          );
        }
      }
      _lastError = e.message;
      await _retryOrFail(item, e);
      return (0, 1);
    } catch (e) {
      _lastError = e.toString();
      await _retryOrFail(item, e);
      return (0, 1);
    }
  }

  Future<(int processed, int failed)> _processInspectionCreate(
      SyncQueueData item, String localInspectionId) async {
    try {
      final local = await _db.getInspection(localInspectionId);
      if (local == null) {
        await _db.markQueueDone(item.id);
        return (0, 0);
      }
      final localChecklists = await _db.checklistsOf(localInspectionId);
      final byType = <String, String>{
        for (final cl in localChecklists) cl.checklistTypeCode: cl.id,
      };
      final types = decodeChecklistTypes(local.checklistTypesJson);
      var workPermits = const <InspectionWorkPermit>[];
      try {
        final rawPermits = jsonDecode(local.workPermitsJson);
        if (rawPermits is List) {
          workPermits = rawPermits
              .map((e) => InspectionWorkPermit.fromJson(
                  Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      } catch (_) {
        workPermits = const [];
      }

      var contractorOrganizationId = local.contractorOrganizationId;
      if (contractorOrganizationId != null &&
          contractorOrganizationId.isNotEmpty) {
        final mappedContractor =
            await _db.lookupServerId(contractorOrganizationId);
        if (mappedContractor != null && mappedContractor.isNotEmpty) {
          contractorOrganizationId = mappedContractor;
        }
      }
      final serverInspection = await _inspections.createInspectionOnServer(
        clientUuid: localInspectionId,
        enterpriseId: local.enterpriseId,
        departmentId: local.departmentId,
        contractorOrganizationId: contractorOrganizationId,
        workPermits: workPermits,
        checklistTypes: types,
        clientChecklistIds: byType,
        workplace: local.workplace,
      );

      // Сопоставляем локальные ID чек-листов серверным (если сервер вернул
      // другие идентификаторы).
      final checklistMap = <String, String>{};
      for (final cl in serverInspection.checklists) {
        final localId = byType[cl.checklistTypeCode];
        if (localId != null && localId != cl.id) {
          checklistMap[localId] = cl.id;
        }
      }
      if (serverInspection.id != localInspectionId || checklistMap.isNotEmpty) {
        await _db.remapInspectionIds(
          oldInspectionId: localInspectionId,
          newInspectionId: serverInspection.id,
          checklistIdMap: checklistMap,
        );
      }
      await _db.saveLocalIdMapping(
        localId: localInspectionId,
        entityType: 'inspection',
        serverId: serverInspection.id,
      );
      final newId = serverInspection.id;

      await _db.applyServerInspection(serverInspection, fullSnapshot: false);

      // Если пользователь уже начал/завершил инспекцию офлайн — сохраняем
      // оптимистичный локальный статус до отправки статусных действий.
      if (local.status != serverInspection.status) {
        await _db.updateInspectionStatusLocal(
          newId,
          local.status,
          startedAt: local.status == 'draft' ? null : local.startedAt,
          completedAt: local.completedAt,
          syncState: 'local',
        );
      }
      await _db.markQueueDone(item.id);
      return (1, 0);
    } on ApiException catch (e) {
      if (e.statusCode == 400 ||
          e.statusCode == 409 ||
          e.statusCode == 404) {
        // Инспекция могла уже быть создана ранее — проверяем серверное состояние.
        try {
          final fresh = await _inspections.getInspection(
            localInspectionId,
            forceRefresh: true,
          );
          if (fresh.id == localInspectionId) {
            await _db.markQueueDone(item.id);
            return (1, 0);
          }
        } catch (_) {
          // Ошибку обработаем ниже.
        }
      }
      _lastError = e.message;
      await _retryOrFail(item, e);
      return (0, 1);
    } catch (e) {
      _lastError = e.toString();
      await _retryOrFail(item, e);
      return (0, 1);
    }
  }

  Future<void> _retryOrFail(SyncQueueData item, Object error) async {
    if (_isNetworkFailure(error)) {
      _networkFailureInRun = true;
    }
    final retryCount = item.retryCount + 1;
    final permanent = retryCount >= maxSyncRetries || _isPermanentError(error);
    final nextAttempt = DateTime.now().toUtc().add(syncBackoff(retryCount));
    await _db.markQueueFailed(
      item.id,
      error.toString(),
      retryCount,
      nextAttempt,
      permanent: permanent,
    );
  }

  bool _isPermanentError(Object error) {
    if (error is ApiException) {
      if (error.isNetworkError) return false;
      final code = error.statusCode;
      if (code != null && code >= 400 && code < 500 && code != 429) {
        return true;
      }
    }
    return false;
  }

  /// Разрешить конфликт ответа: `local` — оставить локальное (повторить
  /// отправку с `force`), `server` — принять серверное состояние.
  Future<void> resolveConflict(int queueId, String choice) async {
    final item = await _db.getQueueItem(queueId);
    if (item == null) return;
    Map<String, dynamic> data = {};
    try {
      data = Map<String, dynamic>.from(jsonDecode(item.payloadJson) as Map);
    } catch (_) {
      // Повреждённый payload — действуем как при выборе сервера.
    }
    if (choice == 'local') {
      data['force'] = true;
      await _db.updateQueuePayload(queueId, jsonEncode(data));
      await _db.retryQueueItem(queueId);
      return;
    }
    final server = data['server'];
    if (server is Map) {
      final s = Map<String, dynamic>.from(server);
      final existing = await _db.getAnswerByLocalId(item.entityId);
      await _db.applyServerAnswer(
        localId: item.entityId,
        inspectionChecklistId: (existing?.inspectionChecklistId ??
            s['inspection_checklist_id'] ??
            '')
            .toString(),
        checklistItemId:
            (existing?.checklistItemId ?? s['checklist_item_id'] ?? '')
                .toString(),
        status: (s['status'] ?? '').toString(),
        naSubtype: s['na_subtype']?.toString(),
        comment: s['comment']?.toString(),
        serverAnswerId: (s['id'] ?? '').toString(),
        serverAnsweredAt: s['answered_at']?.toString(),
        serverUpdatedAt: s['updated_at'] != null
            ? DateTime.tryParse(s['updated_at'].toString())
            : null,
        isAuto: s['is_auto'] as bool? ?? false,
      );
    } else {
      // Серверного состояния в ответе нет — повторяем отправку локального.
      data['force'] = true;
      await _db.updateQueuePayload(queueId, jsonEncode(data));
      await _db.retryQueueItem(queueId);
      return;
    }
    await _db.markQueueDone(queueId);
    notifyListeners();
  }

  bool _payloadHasFlag(String payloadJson, String key) {
    if (payloadJson.isEmpty) return false;
    try {
      final data = jsonDecode(payloadJson);
      return data is Map && data[key] == true;
    } catch (_) {
      return false;
    }
  }
}
