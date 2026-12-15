import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../core/di/app_services.dart';
import '../../data/local/app_database.dart';
import '../../data/models/photo.dart';
import '../../data/repositories/media_repository.dart';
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

  late final MediaRepository _media;
  late final AppDatabase _db;
  final _photoService = PhotoService();

  List<InspectionPhoto> _serverPhotos = [];
  List<LocalPhoto> _localPhotos = [];
  bool _loading = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _media = AppServices.instance.mediaRepository;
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
    if (widget.answerId != null || _localPhotos.isNotEmpty) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    // Сначала показываем локальные фото (работает и без сети).
    final local = await _db.photosOfAnswer(widget.localAnswerId);
    if (mounted) {
      setState(() => _localPhotos = local);
    }
    try {
      List<InspectionPhoto> server = [];
      final answerId = widget.answerId;
      if (answerId != null && answerId.isNotEmpty) {
        server = await _media.photosOf(answerId);
      }
      final serverIds = server.map((p) => p.id).toSet();

      // Безопасная очистка: локальную копию удаляем только тогда, когда
      // сервер уже подтвердил наличие фото. Иначе (например, при ещё не
      // известном `answerId`) локальный снимок остаётся видимым и не пропадает.
      final keep = <LocalPhoto>[];
      for (final p in local) {
        if (p.uploaded &&
            p.serverPhotoId != null &&
            serverIds.contains(p.serverPhotoId)) {
          await _deleteLocalSilently(p);
        } else {
          keep.add(p);
        }
      }

      if (!mounted) return;
      setState(() {
        _localPhotos = keep;
        _serverPhotos = server;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        // Офлайн: локальные фото остаются видимыми, показываем предупреждение.
        _error = local.isEmpty ? null : 'Серверные фото недоступны без сети';
        _loading = false;
      });
    }
  }

  /// Удалить локальную копию (файл + запись) без влияния на UI.
  Future<void> _deleteLocalSilently(LocalPhoto photo) async {
    try {
      final file = File(photo.localPath);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // Файл мог быть уже удалён — не критично.
    }
    await _db.deleteLocalPhoto(photo.localId);
  }

  Future<void> _add() async {
    if (widget.readOnly) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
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
      final currentCount = _serverPhotos.length +
          _localPhotos.where((p) => !p.uploaded).length;
      if (size > maxPhotoSizeBytes) {
        if (mounted) {
          setState(() {
            _error = 'Фото больше 10 МБ — уменьшите снимок';
            _busy = false;
          });
        }
        return;
      }
      if (currentCount >= maxPhotosPerAnswer) {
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

      // 2. Пытаемся сразу отправить, если ответ уже синхронизирован.
      final answerId = widget.answerId;
      var uploaded = false;
      if (answerId != null && answerId.isNotEmpty) {
        try {
          final photo = await _media.upload(
            answerId: answerId,
            filePath: captured.file.path,
            fileName: captured.file.path.split(Platform.pathSeparator).last,
            mimeType: 'image/jpeg',
            latitude: captured.latitude,
            longitude: captured.longitude,
          );
          await _db.markPhotoUploaded(localId, photo.id);
          await _db.markQueueDoneByEntity('photo', localId);
          if (mounted) {
            setState(() => _serverPhotos = [..._serverPhotos, photo]);
          }
          uploaded = true;
        } catch (_) {
          // Оставляем в локальной очереди — отправим при синхронизации.
        }
      }

      // 3. Обновляем список локальных фото из БД (без дубликатов).
      final local = await _db.photosOfAnswer(widget.localAnswerId);
      if (!mounted) return;
      setState(() {
        _localPhotos = local.where((p) => !p.uploaded).toList();
        _busy = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              uploaded
                  ? 'Фото загружено'
                  : 'Фото сохранено локально — отправится при синхронизации',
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

  Future<void> _delete(InspectionPhoto photo) async {
    try {
      await _media.delete(photo.id);
      if (!mounted) return;
      setState(() =>
          _serverPhotos = _serverPhotos.where((p) => p.id != photo.id).toList());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _deleteLocal(LocalPhoto photo) async {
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
      builder: (_) => Dialog(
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
    final required = widget.required;
    // Показываем локальные фото, пока их копия не подтверждена сервером —
    // это гарантирует, что загруженный снимок не «исчезает» из UI.
    final serverIds = _serverPhotos.map((p) => p.id).toSet();
    final localVisible = _localPhotos
        .where((p) =>
            !(p.uploaded &&
                p.serverPhotoId != null &&
                serverIds.contains(p.serverPhotoId)))
        .toList();
    final count = _serverPhotos.length + localVisible.length;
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
                  ? 'Загрузка…'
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
                ...localVisible.map((p) {
                  final provider = FileImage(File(p.localPath));
                  return _thumb(
                    provider: provider,
                    onTap: () => _preview(provider),
                    badge: p.uploaded
                        ? null
                        : const Icon(Icons.cloud_upload_outlined,
                            size: 14, color: Colors.white),
                    onDelete:
                        widget.readOnly ? null : () => _deleteLocal(p),
                  );
                }),
                ..._serverPhotos.map((p) {
                  final provider = NetworkImage(
                    _media.contentUrl(p.id),
                    headers: token != null
                        ? {'Authorization': 'Bearer $token'}
                        : null,
                  );
                  return _thumb(
                    provider: provider,
                    onTap: () => _preview(provider),
                    onDelete: widget.readOnly ? null : () => _delete(p),
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }

  Widget _thumb({
    required ImageProvider provider,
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
              image: DecorationImage(image: provider, fit: BoxFit.cover),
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
