import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/local/app_database.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../data/repositories/media_repository.dart';

/// Результат одного прохода синхронизации.
class SyncResult {
  const SyncResult({this.pushedAnswers = 0, this.failedAnswers = 0, this.uploadedPhotos = 0});

  final int pushedAnswers;
  final int failedAnswers;
  final int uploadedPhotos;

  bool get hasWork => pushedAnswers > 0 || failedAnswers > 0 || uploadedPhotos > 0;
}

/// Движок офлайн-синхронизации.
///
/// Порядок: сначала отправляются ответы (dirty), затем — локальные фото
/// (только после того, как у ответа появился серверный `answer_id`).
///
/// Наследует [ChangeNotifier] и уведомляет подписчиков по завершении каждого
/// прохода, чтобы открытые экраны могли обновить серверные `answer_id`
/// и перечитать список фото (иначе загруженное фото «исчезает» из UI).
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
    try {
      pushed = await _pushAnswers();
      uploaded = await _uploadPhotos();
    } finally {
      _running = false;
      notifyListeners();
    }
    return SyncResult(
      pushedAnswers: pushed,
      failedAnswers: failed,
      uploadedPhotos: uploaded,
    );
  }

  Future<int> _pushAnswers() async {
    final dirty = await _db.dirtyAnswers();
    if (dirty.isEmpty) return 0;

    final grouped = <String, List<LocalAnswer>>{};
    for (final answer in dirty) {
      grouped.putIfAbsent(answer.inspectionChecklistId, () => []).add(answer);
    }

    var pushed = 0;
    for (final entry in grouped.entries) {
      final payload = entry.value
          .map((a) => {
                'checklist_item_id': a.checklistItemId,
                'status': a.status,
                'na_subtype': a.naSubtype,
                'comment': a.comment,
                'is_offline': true,
              })
          .toList();
      try {
        final response = await _inspections.saveAnswers(entry.key, payload);
        for (final answer in entry.value) {
          final serverId = response.answerIds[answer.checklistItemId] ?? '';
          await _db.markAnswerSynced(answer.localId, serverId);
          pushed++;
        }
      } catch (_) {
        // Оставляем в очереди — повторим в следующий раз.
      }
    }
    return pushed;
  }

  Future<int> _uploadPhotos() async {
    final photos = await _db.unsyncedPhotos();
    var uploaded = 0;
    for (final photo in photos) {
      final answer = await _db.getAnswerByLocalId(photo.answerLocalId);
      final serverAnswerId = answer?.serverAnswerId;
      if (serverAnswerId == null || serverAnswerId.isEmpty) continue;
      try {
        final uploadedPhoto = await _media.upload(
          answerId: serverAnswerId,
          filePath: photo.localPath,
          mimeType: photo.mimeType,
          latitude: photo.latitude,
          longitude: photo.longitude,
        );
        await _db.markPhotoUploaded(photo.localId, uploadedPhoto.id);
        uploaded++;
      } catch (_) {
        // Повторим позже.
      }
    }
    return uploaded;
  }
}
