import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/di/app_services.dart';
import '../../core/network/connectivity_service.dart';
import '../../data/local/app_database.dart';
import 'photo_service.dart';

/// Секция фотоматериалов к пункту чек-листа.
///
/// Офлайн-первый режим: снятое фото сразу сохраняется в локальную БД
/// (`LocalPhotos`) и отправляется на сервер при наличии сети. Если ответ ещё
/// не синхронизирован (`answerId == null`) — фото остаётся в очереди и уйдёт
/// при первой же синхронизации.
class PhotoSection extends StatefulWidget {
  const PhotoSection({
    super.key,
    required this.answerId,
    required this.localAnswerId,
    this.required = false,
    this.readOnly = false,
  });

  /// Серверный ID ответа (может быть null до синхронизации).
  final String? answerId;

  /// Локальный ID ответа (ключ `LocalAnswers.localId`) — для офлайн-хранения.
  final String localAnswerId;

  final bool required;
  final bool readOnly;

  @override
  State<PhotoSection> createState() => _PhotoSectionState();
}

class _PhotoSectionState extends State<PhotoSection> {
  static const _uuid = Uuid();
  static const int maxPhotosPerAnswer = 10;
  static const int maxPhotoSizeBytes = 10 * 1024 * 1024;
  static const int _thumbSize = 144;

  late final AppDatabase _db;
  final _photoService = PhotoService();

  List<CachedPhoto> _cachedPhotos = [];
  List<LocalPhoto> _localPhotos = [];
  bool _loading = false;
  bool _busy = false;
  bool _retryingPhotos = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _db = AppServices.instance.database;
    AppServices.instance.syncService.addListener(_onSyncCompleted);
    _load();
  }

  @override
  void didUpdateWidget(covariant PhotoSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answerId != widget.answerId ||
        oldWidget.localAnswerId != widget.localAnswerId) {
      _load();
    }
  }

  @override
  void dispose() {
    AppServices.instance.syncService.removeListener(_onSyncCompleted);
    super.dispose();
  }

  /// После синхронизации перечитываем список, чтобы подтянуть серверные фото.
  void _onSyncCompleted() {
    if (!mounted) return;
    _load();
  }

  Future<void> _load({bool triggerDownload = true}) async {
    // Все фото берутся из локальной БД/кэша (без сетевых запросов).
    final local = _existingLocal(
      await _db.photosOfAnswer(widget.localAnswerId),
    );
    final cached = await _db.cachedPhotosForAnswer(
      answerId: widget.answerId,
      answerLocalId: widget.localAnswerId,
    );
    if (!mounted) return;
    setState(() {
      _localPhotos = local;
      _cachedPhotos = cached;
      _loading = false;
      _error = null;
    });
    if (triggerDownload && !_retryingPhotos && _hasMissingCachedPhotos()) {
      unawaited(_downloadMissingCached());
    }
  }

  bool _hasMissingCachedPhotos() {
    for (final photo in _cachedPhotos) {
      final path = photo.localPath;
      if (path == null || path.isEmpty) return true;
      try {
        if (!File(path).existsSync()) return true;
      } catch (_) {
        return true;
      }
    }
    return false;
  }

  /// Дозагрузить отсутствующие локальные файлы серверных фото (только онлайн).
  Future<void> _downloadMissingCached() async {
    if (_retryingPhotos) return;
    if (!AppServices.instance.connectivity.online) return;
    _retryingPhotos = true;
    setState(() => _loading = true);
    try {
      await AppServices.instance.photoCacheService.downloadMissingWithReport(
        onPhotoError: (serverPhotoId, error) {
          if (mounted) setState(() {});
        },
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      _retryingPhotos = false;
      if (mounted) {
        await _load(triggerDownload: false);
      }
    }
  }

  /// Оставить только локальные записи, файлы которых ещё существуют.
  List<LocalPhoto> _existingLocal(List<LocalPhoto> photos) {
    return photos.where((p) {
      try {
        return File(p.localPath).existsSync();
      } catch (_) {
        return false;
      }
    }).toList();
  }

  Set<String> get _localServerIds => _localPhotos
      .where((p) => p.uploaded && p.serverPhotoId != null)
      .map((p) => p.serverPhotoId!)
      .toSet();

  List<CachedPhoto> get _visibleCached {
    final localIds = _localServerIds;
    return _cachedPhotos
        .where((p) => !localIds.contains(p.serverPhotoId))
        .toList();
  }

  int get _photoCount => _localPhotos.length + _visibleCached.length;

  Future<void> _add() async {
    if (widget.readOnly) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(ctx).bottom + 8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Сделать фото'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Выбрать из галереи'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final captured = await _photoService.capture(source: source);
      if (captured == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }

      final size = await captured.file.length();
      if (size > maxPhotoSizeBytes) {
        if (mounted) {
          setState(() {
            _error = 'Фото больше 10 МБ — уменьшите снимок';
            _busy = false;
          });
        }
        return;
      }
      if (_photoCount >= maxPhotosPerAnswer) {
        if (mounted) {
          setState(() {
            _error = 'Не больше $maxPhotosPerAnswer фото на один ответ';
            _busy = false;
          });
        }
        return;
      }

      // 1. Сразу сохраняем локально (офлайн-первый): фото не потеряется.
      final localId = _uuid.v4();
      await _db.insertLocalPhoto(
        localId: localId,
        answerLocalId: widget.localAnswerId,
        localPath: captured.file.path,
        mimeType: 'image/jpeg',
        fileSize: size,
        latitude: captured.latitude,
        longitude: captured.longitude,
      );
      await _db.enqueuePhotoUpload(localId);

      // 2. Сразу показываем снимок в чек-листе из локального файла.
      // На сервер фото уйдёт только при синхронизации по кнопке
      // начала/завершения инспекции.
      final local = _existingLocal(
        await _db.photosOfAnswer(widget.localAnswerId),
      );
      if (!mounted) return;
      setState(() {
        _localPhotos = local;
        _busy = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Фото сохранено локально — отправится при синхронизации',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _busy = false;
      });
    }
  }

  Future<void> _deleteCached(CachedPhoto photo) async {
    // Удаление серверного фото уходит в очередь. Локальный файл и запись
    // сохраняем до успешного удаления на сервере, скрывая фото через флаг.
    await _db.enqueuePhotoDelete(photo.serverPhotoId);
    await _db.markCachedPhotoDeleted(photo.serverPhotoId);
    if (!mounted) return;
    setState(() {
      _cachedPhotos = _cachedPhotos
          .where((p) => p.serverPhotoId != photo.serverPhotoId)
          .toList();
      _localPhotos = _localPhotos
          .where((p) => p.serverPhotoId != photo.serverPhotoId)
          .toList();
    });
  }

  Future<void> _deleteLocal(LocalPhoto photo) async {
    if (photo.uploaded && photo.serverPhotoId != null) {
      // Снимок уже на сервере — ставим удаление в очередь и скрываем запись,
      // но файл удаляем только после подтверждения сервером.
      await _db.enqueuePhotoDelete(photo.serverPhotoId!);
      await _db.markCachedPhotoDeleted(photo.serverPhotoId!);
      await _db.deleteLocalPhoto(photo.localId);
      if (!mounted) return;
      setState(() {
        _localPhotos = _localPhotos
            .where((p) => p.localId != photo.localId)
            .toList();
        _cachedPhotos = _cachedPhotos
            .where((p) => p.serverPhotoId != photo.serverPhotoId)
            .toList();
      });
      return;
    }
    try {
      final file = File(photo.localPath);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // Файл мог быть уже удалён — не критично.
    }
    await _db.deleteLocalPhoto(photo.localId);
    await _db.markQueueDoneByEntity('photo', photo.localId);
    if (!mounted) return;
    setState(() =>
        _localPhotos = _localPhotos.where((p) => p.localId != photo.localId).toList());
  }

  void _preview(ImageProvider provider) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.viewPaddingOf(dialogContext).bottom,
        ),
        child: InteractiveViewer(
          child: Image(image: provider),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final token = AppServices.instance.tokenStorage.accessToken;
    final offline = context.watch<ConnectivityService>().offline;
    final required = widget.required;
    final cachedVisible = _visibleCached;
    final count = _localPhotos.length + cachedVisible.length;
    final showRequiredError = required && !widget.readOnly && count == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.add_a_photo_outlined),
              onPressed: widget.readOnly || _busy ? null : _add,
              tooltip: 'Прикрепить фото',
            ),
            Text(
              _busy
                  ? 'Сохранение…'
                  : count == 0
                      ? (required ? 'Фото обязательно' : 'Прикрепить фото')
                      : 'Фото: $count',
              style: TextStyle(
                color: showRequiredError ? theme.colorScheme.error : null,
              ),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
        if (_error != null)
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        if (count > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._localPhotos.map((p) {
                  final file = File(p.localPath);
                  final thumbProvider = ResizeImage(
                    FileImage(file),
                    width: _thumbSize,
                  );
                  return _thumb(
                    provider: thumbProvider,
                    onTap: () => _preview(FileImage(file)),
                    badge: p.uploaded
                        ? null
                        : const Icon(Icons.cloud_upload_outlined,
                            size: 14, color: Colors.white),
                    onDelete:
                        widget.readOnly ? null : () => _deleteLocal(p),
                  );
                }),
                ...cachedVisible.map((p) {
                  final localPath = p.localPath;
                  final fileExists = localPath != null &&
                      localPath.isNotEmpty &&
                      File(localPath).existsSync();
                  final cacheError =
                      AppServices.instance.photoCacheService.errorFor(
                    p.serverPhotoId,
                  );
                  if (fileExists) {
                    final fileImage = FileImage(File(localPath));
                    return _thumb(
                      provider: ResizeImage(fileImage, width: _thumbSize),
                      onTap: () => _preview(fileImage),
                      onDelete:
                          widget.readOnly ? null : () => _deleteCached(p),
                    );
                  }
                  if (!offline) {
                    final networkImage = NetworkImage(
                      AppServices.instance.mediaApi.contentUrl(p.serverPhotoId),
                      headers: token != null
                          ? {'Authorization': 'Bearer $token'}
                          : null,
                    );
                    return _thumb(
                      provider:
                          ResizeImage(networkImage, width: _thumbSize),
                      onTap: () => _preview(networkImage),
                      onDelete:
                          widget.readOnly ? null : () => _deleteCached(p),
                      badge: cacheError != null || _retryingPhotos
                          ? const Icon(Icons.cloud_download_outlined,
                              size: 14, color: Colors.white)
                          : null,
                    );
                  }
                  return _thumb(
                    provider: null,
                    onTap: () {
                      final message = cacheError != null
                          ? 'Не удалось скачать фото: $cacheError'
                          : 'Фото не сохранено в локальном кэше — '
                              'подключитесь к сети, чтобы скачать';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(message)),
                      );
                    },
                    onDelete: widget.readOnly ? null : () => _deleteCached(p),
                    badge: Icon(
                      cacheError != null
                          ? Icons.error_outline
                          : Icons.cloud_off_outlined,
                      size: 14,
                      color: Colors.white,
                    ),
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }

  Widget _thumb({
    required ImageProvider? provider,
    required VoidCallback onTap,
    Widget? badge,
    VoidCallback? onDelete,
  }) {
    return Stack(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Theme.of(context).dividerColor),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            clipBehavior: Clip.antiAlias,
            child: provider == null
                ? const Center(
                    child: Icon(Icons.image_not_supported_outlined, size: 28),
                  )
                : Image(
                    image: provider,
                    fit: BoxFit.cover,
                    width: 72,
                    height: 72,
                    errorBuilder: (_, _, _) => const Center(
                      child: Icon(Icons.broken_image_outlined, size: 28),
                    ),
                  ),
          ),
        ),
        if (badge != null)
          Positioned(
            left: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                ),
              ),
              padding: const EdgeInsets.all(2),
              child: badge,
            ),
          ),
        if (onDelete != null)
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(2),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}
