import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/local/app_database.dart';
import '../../data/repositories/media_repository.dart';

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
  Future<int> downloadMissing({
    void Function(int done, int total)? onProgress,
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
      onProgress?.call(0, 0);
      return 0;
    }

    final dir = await _cacheDirectory();
    var downloaded = 0;
    onProgress?.call(0, missing.length);
    for (final photo in missing) {
      try {
        final bytes = await _media.download(photo.serverPhotoId);
        if (bytes.isEmpty) continue;
        final file = File(p.join(
          dir.path,
          '${photo.serverPhotoId}${_extension(photo.mimeType)}',
        ));
        await file.writeAsBytes(bytes, flush: true);
        await _db.setCachedPhotoLocalPath(
          photo.serverPhotoId,
          file.path,
          thumbnailPath: file.path,
        );
        downloaded++;
      } catch (_) {
        // Ошибка скачивания отдельного фото не должна прерывать синхронизацию.
      }
      onProgress?.call(downloaded, missing.length);
    }
    return downloaded;
  }
}
