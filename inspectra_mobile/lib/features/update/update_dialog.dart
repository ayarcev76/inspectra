import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/update/update_service.dart';

/// Показать диалог доступного обновления и запустить скачивание/установку.
Future<void> showUpdateDialog(
  BuildContext context, {
  required AppUpdateInfo info,
  required AppUpdateService service,
  required String currentVersion,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => UpdateDialog(
      info: info,
      service: service,
      currentVersion: currentVersion,
    ),
  );
}

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.info,
    required this.service,
    required this.currentVersion,
  });

  final AppUpdateInfo info;
  final AppUpdateService service;
  final String currentVersion;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> with WidgetsBindingObserver {
  bool _downloading = false;
  double? _progress;
  String? _apkPath;
  String? _error;
  bool _installing = false;
  bool _needsPermission = false;
  bool _installStarted = false;
  bool _permissionCheckRunning = false;

  bool get _busy => _downloading || _installing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _needsPermission) {
      _retryAfterPermission();
    }
  }

  Future<void> _retryAfterPermission() async {
    if (_permissionCheckRunning || _apkPath == null) return;
    _permissionCheckRunning = true;
    try {
      final can = await widget.service.canInstallApk();
      if (!mounted) return;
      if (can) {
        setState(() {
          _needsPermission = false;
          _installing = true;
        });
        await _installApk(_apkPath!);
      }
    } catch (_) {
      // Разрешение проверяется снова при нажатии кнопки.
    } finally {
      _permissionCheckRunning = false;
    }
  }

  Future<void> _downloadAndInstall() async {
    if (_busy) return;
    setState(() {
      _error = null;
      _installing = false;
    });

    var path = _apkPath;
    if (path == null || !await File(path).exists()) {
      setState(() {
        _downloading = true;
        _progress = 0;
      });
      try {
        path = await widget.service.downloadUpdate(
          widget.info,
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress);
          },
        );
        _apkPath = path;
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _downloading = false;
          _error = e is UpdateException
              ? e.message
              : 'Не удалось скачать обновление. Проверьте подключение к интернету.';
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _progress = 1;
        _installing = true;
      });
    }

    await _installApk(path);
  }

  Future<void> _installApk(String path) async {
    try {
      final can = await widget.service.canInstallApk();
      if (!mounted) return;
      if (!can) {
        await widget.service.openInstallPermissionSettings();
        if (!mounted) return;
        setState(() {
          _installing = false;
          _needsPermission = true;
        });
        return;
      }

      final result = await widget.service.installApk(path);
      if (!mounted) return;
      if (result.permissionRequired) {
        setState(() {
          _installing = false;
          _needsPermission = true;
        });
        return;
      }
      setState(() {
        _installing = false;
        _needsPermission = false;
        _installStarted = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _installing = false;
        _needsPermission = false;
        _error = e is UpdateException
            ? e.message
            : 'Не удалось запустить установку обновления';
      });
    }
  }

  Future<void> _openSettings() async {
    try {
      await widget.service.openInstallPermissionSettings();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is UpdateException
            ? e.message
            : 'Не удалось открыть настройки разрешений';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notes = widget.info.releaseNotes;
    return AlertDialog(
      icon: const Icon(Icons.system_update, color: Color(0xFF1976D2), size: 32),
      title: const Text('Доступно обновление'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Установлена версия ${widget.currentVersion}. '
              'Доступна версия ${widget.info.version}.',
              style: theme.textTheme.bodyMedium,
            ),
            if (notes != null && notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  notes.length > 1500 ? '${notes.substring(0, 1500)}…' : notes,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (_downloading) ...[
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 8),
              Text(
                _progress == null
                    ? 'Загрузка…'
                    : 'Загрузка… ${(_progress! * 100).round()}%',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (_installing) ...[
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text('Подготовка установки…'),
                ],
              ),
            ],
            if (_needsPermission) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Разрешите установку из этого источника в настройках, '
                  'затем вернитесь в приложение — установка продолжится автоматически.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.center,
                child: OutlinedButton(
                  onPressed: _openSettings,
                  child: const Text('Открыть настройки'),
                ),
              ),
            ],
            if (_installStarted) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Окно установки открыто. После установки новая версия запустится автоматически.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!_installStarted)
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Позже'),
          ),
        FilledButton(
          onPressed: _busy || _installStarted ? null : _downloadAndInstall,
          child: Text(
            _downloading
                ? 'Загрузка…'
                : _apkPath != null
                    ? 'Установить'
                    : 'Скачать и установить',
          ),
        ),
      ],
    );
  }
}
