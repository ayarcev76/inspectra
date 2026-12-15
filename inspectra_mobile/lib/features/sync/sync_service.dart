import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../data/repositories/media_repository.dart';

/// Максимальное число автоматических попыток перед переходом в `failed`.
const int maxSyncRetries = 5;

/// Экспоненциальная задержка перед следующей попыткой синхронизации.
Duration syncBackoff(int retryCount) {
  final seconds = math.min(30 * math.pow(2, retryCount).toInt(), 1800);
  return Duration(seconds: seconds);
}

/// Результат одного прохода синхронизации.
class SyncResult {
  const SyncResult({
    this.pushedAnswers = 0,
    this.failedAnswers = 0,
    this.uploadedPhotos = 0,
    this.conflictAnswers = 0,
  });

  final int pushedAnswers;
  final int failedAnswers;
  final int uploadedPhotos;
  final int conflictAnswers;

  bool get hasWork =>
      pushedAnswers > 0 ||
      failedAnswers > 0 ||
      uploadedPhotos > 0 ||
      conflictAnswers > 0;
}

/// Движок офлайн-синхронизации.
///
/// Работает по persistent-очереди [SyncQueue]:
/// 1. ответы (`answer`: `upsert`/`delete`) — с идемпотентным
///    `client_answer_id` и оптимистической проверкой версии (`base_updated_at`);
/// 2. фото (`photo`: `upload`) — только после появления серверного `answer_id`.
///
/// Ошибки сети/сервера повторяются с экспоненциальным backoff
/// ([syncBackoff]); после [maxSyncRetries] операция переходит в `failed`
/// и доступна для ручного повтора. Конфликт версий (409) сохраняется со
/// статусом `conflict` и разрешается через [resolveConflict].
class SyncService extends ChangeNotifier {
  SyncService({
    required AppDatabase db,
    required InspectionsRepository inspections,
    required MediaRepository media,
  })  : _db = db,
        _inspections = inspections,
        _media = media;

  final AppDatabase _db;
  final InspectionsRepository _inspections;
  final MediaRepository _media;

  bool _running = false;
  bool get running => _running;

  Future<SyncResult> runOnce() async {
    if (_running) return const SyncResult();
    _running = true;
    var pushed = 0;
    var failed = 0;
    var uploaded = 0;
    var conflicts = 0;
    try {
      await _ensureDirtyQueued();
      final queue = await _db.pendingQueue(limit: 500);
      // Ответы синхронизируем раньше фото: фото привязано к answer_id.
      final ordered = [
        ...queue.where((q) => q.entityType == 'answer'),
        ...queue.where((q) => q.entityType == 'photo'),
        ...queue.where((q) => q.entityType != 'answer' && q.entityType != 'photo'),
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
        } else {
          await _db.markQueueDone(item.id);
        }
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
    );
  }

  /// Ответы, сохранённые до появления очереди, один раз ставим в очередь.
  Future<void> _ensureDirtyQueued() async {
    final dirty = await _db.dirtyAnswers();
    for (final answer in dirty) {
      if (!await _db.hasActiveQueueItem('answer', answer.localId)) {
        await _db.enqueueAnswerUpsert(answer.localId);
      }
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
      await _db.markAnswerSynced(
        answer.localId,
        serverId,
        serverUpdatedAt: DateTime.now().toUtc(),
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
      await _retryOrFail(item, e);
      return (0, 1, 0);
    } catch (e) {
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
      await _retryOrFail(item, e);
      return (0, 1, 0);
    }
  }

  Future<(int uploaded, int failed)> _processPhoto(SyncQueueData item) async {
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
      await _db.markQueueDone(item.id);
      return (1, 0);
    } catch (e) {
      await _retryOrFail(item, e);
      return (0, 1);
    }
  }

  Future<void> _retryOrFail(SyncQueueData item, Object error) async {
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
