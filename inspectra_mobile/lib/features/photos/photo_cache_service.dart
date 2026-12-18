import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/local/app_database.dart';
import '../../data/repositories/media_repository.dart';

/// Итог дозагрузки серверных фото в локальный кэш.
class PhotoCacheDownloadResult {
  const PhotoCacheDownloadResult({
    required this.downloaded,
    required this.failed,
    required this.total,
    this.errors = const {},
  });

  final int downloaded;
  final int failed;
  final int total;
  final Map<String, String> errors;

  bool get hasFailures => failed > 0;
}

/// Скачивание и локальный кэш серверных фото (для работы без сети).
class PhotoCacheService {
  PhotoCacheService({
    required MediaRepository media,
    required AppDatabase db,
    Future<Directory> Function()? directoryProvider,
  })  : _media = media,
        _db = db,
        _directoryProvider = directoryProvider;

  final MediaRepository _media;
  final AppDatabase _db;
  final Future<Directory> Function()? _directoryProvider;

  final Map<String, String> _lastErrors = {};

  /// Ошибки последней/текущей дозагрузки по serverPhotoId.
  Map<String, String> get lastErrors => Map.unmodifiable(_lastErrors);

  String? errorFor(String serverPhotoId) => _lastErrors[serverPhotoId];

  Future<Directory> _cacheDirectory() async {
    final base = await (_directoryProvider?.call() ??
        getApplicationDocumentsDirectory());
    final dir = Directory(p.join(base.path, 'photos_cache'));
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  String _extension(String? mimeType) {
    switch (mimeType) {
      case 'image/png':
        return '.png';
      case 'image/webp':
        return '.webp';
      default:
        return '.jpg';
    }
  }

  /// Скачать все серверные фото, для которых ещё нет локального файла.
  ///
  /// Возвращает количество успешно скачанных фото (совместимость).
  Future<int> downloadMissing({
    void Function(int done, int total)? onProgress,
    void Function(String serverPhotoId, Object error)? onPhotoError,
  }) async {
    final result = await downloadMissingWithReport(
      onProgress: onProgress,
      onPhotoError: onPhotoError,
    );
    return result.downloaded;
  }

  /// Скачать недостающие серверные фото с полным отчётом об ошибках.
  ///
  /// Ошибка отдельного фото не прерывает остальные, но сохраняется в
  /// [lastErrors]/[errors], чтобы UI мог показать состояние и повторить
  /// загрузку при следующем открытии/синхронизации.
  Future<PhotoCacheDownloadResult> downloadMissingWithReport({
    void Function(int done, int total)? onProgress,
    void Function(String serverPhotoId, Object error)? onPhotoError,
  }) async {
    final photos = await _db.allCachedPhotos();
    final missing = photos.where((photo) {
      final path = photo.localPath;
      if (path == null || path.isEmpty) return true;
      try {
        return !File(path).existsSync();
      } catch (_) {
        return true;
      }
    }).toList();
    if (missing.isEmpty) {
      _lastErrors.clear();
      onProgress?.call(0, 0);
      return const PhotoCacheDownloadResult(
        downloaded: 0,
        failed: 0,
        total: 0,
      );
    }

    final dir = await _cacheDirectory();
    var downloaded = 0;
    var failed = 0;
    final errors = <String, String>{};
    onProgress?.call(0, missing.length);
    for (final photo in missing) {
      try {
        final bytes = await _media.download(photo.serverPhotoId);
        if (bytes.isEmpty) {
          throw StateError('Сервер вернул пустой файл фото');
        }
        final target = File(p.join(
          dir.path,
          '${photo.serverPhotoId}${_extension(photo.mimeType)}',
        ));
        final temp = File('${target.path}.part');
        try {
          await temp.writeAsBytes(bytes, flush: true);
          if (await target.exists()) {
            await target.delete();
          }
          await temp.rename(target.path);
        } catch (e) {
          try {
            if (await temp.exists()) await temp.delete();
          } catch (_) {
            // Не удалось очистить временный файл — не маскируем исходную ошибку.
          }
          rethrow;
        }
        await _db.setCachedPhotoLocalPath(
          photo.serverPhotoId,
          target.path,
          thumbnailPath: target.path,
        );
        _lastErrors.remove(photo.serverPhotoId);
        downloaded++;
      } catch (e) {
        failed++;
        final message = e.toString();
        errors[photo.serverPhotoId] = message;
        _lastErrors[photo.serverPhotoId] = message;
        onPhotoError?.call(photo.serverPhotoId, e);
      }
      onProgress?.call(downloaded, missing.length);
    }
    return PhotoCacheDownloadResult(
      downloaded: downloaded,
      failed: failed,
      total: missing.length,
      errors: Map.unmodifiable(errors),
    );
  }
}
