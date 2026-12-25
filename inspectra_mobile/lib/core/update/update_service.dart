import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Информация о доступном на GitHub обновлении приложения.
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.version,
    required this.tagName,
    required this.downloadUrl,
    this.releaseNotes,
    this.sizeBytes,
  });

  final String version;
  final String tagName;
  final String downloadUrl;
  final String? releaseNotes;
  final int? sizeBytes;
}

/// Результат запуска системного окна установки APK.
class ApkInstallResult {
  const ApkInstallResult({required this.started, this.permissionRequired = false});

  final bool started;
  final bool permissionRequired;
}

/// Сервис проверки обновлений через GitHub Releases и установки APK.
class AppUpdateService {
  AppUpdateService({
    Dio? dio,
    Dio? downloadDio,
    Future<String> Function()? currentVersionProvider,
    MethodChannel? channel,
  })  : _dio = dio ?? Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'InspectraMobile',
          },
        )),
        _downloadDio = downloadDio ?? Dio(BaseOptions(
          followRedirects: true,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(minutes: 5),
          headers: const {'User-Agent': 'InspectraMobile'},
        )),
        _currentVersionProvider = currentVersionProvider ?? _loadCurrentVersion,
        _channel = channel ?? const MethodChannel('com.inspectra.inspectra_mobile/update');

  static const String latestReleaseUrl =
      'https://api.github.com/repos/ayarcev76/inspectra/releases/latest';
  static const String apkAssetName = 'inspectra-mobile.apk';

  final Dio _dio;
  final Dio _downloadDio;
  final Future<String> Function() _currentVersionProvider;
  final MethodChannel _channel;

  Future<AppUpdateInfo?>? _checkInFlight;
  String? _currentVersion;

  /// Текущая версия приложения (versionName из pubspec/AndroidManifest).
  Future<String> getCurrentVersion() async {
    return _currentVersion ??= await _currentVersionProvider();
  }

  static Future<String> _loadCurrentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  /// Проверить последний релиз на GitHub. Возвращает описание обновления,
  /// если версия на GitHub новее установленной.
  Future<AppUpdateInfo?> checkForUpdate() {
    final inFlight = _checkInFlight;
    if (inFlight != null) return inFlight;
    final future = _doCheckForUpdate();
    _checkInFlight = future;
    future.whenComplete(() {
      if (identical(_checkInFlight, future)) _checkInFlight = null;
    });
    return future;
  }

  Future<AppUpdateInfo?> _doCheckForUpdate() async {
    final response = await _dio.get<dynamic>(
      latestReleaseUrl,
      options: Options(responseType: ResponseType.json),
    );
    final data = response.data;
    if (data is! Map) return null;
    final currentVersion = await getCurrentVersion();
    return parseReleaseUpdate(Map<String, dynamic>.from(data), currentVersion);
  }

  /// Скачать APK обновления во временную папку приложения.
  Future<String> downloadUpdate(
    AppUpdateInfo info, {
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final updatesDir = Directory('${tempDir.path}${Platform.pathSeparator}updates');
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    final safeVersion = info.version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final filePath =
        '${updatesDir.path}${Platform.pathSeparator}inspectra-mobile-$safeVersion.apk';
    final file = File(filePath);
    if (await file.exists()) await file.delete();

    await _downloadDio.download(
      info.downloadUrl,
      filePath,
      cancelToken: cancelToken,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress?.call((received / total).clamp(0.0, 1.0));
        }
      },
    );

    final downloaded = File(filePath);
    if (!await downloaded.exists() || await downloaded.length() == 0) {
      throw const UpdateException('Не удалось скачать файл обновления');
    }
    final expected = info.sizeBytes;
    if (expected != null && expected > 0) {
      final actual = await downloaded.length();
      if (actual != expected) {
        await downloaded.delete();
        throw const UpdateException('Файл обновления скачан не полностью');
      }
    }
    onProgress?.call(1.0);
    return filePath;
  }

  /// Разрешена ли установка APK из приложения (Android 8+).
  Future<bool> canInstallApk() async {
    if (!Platform.isAndroid) return false;
    final result = await _channel.invokeMethod<bool>('canInstall');
    return result ?? false;
  }

  /// Открыть системные настройки разрешения установки неизвестных приложений.
  Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod('openInstallSettings');
  }

  /// Запустить системный установщик APK.
  Future<ApkInstallResult> installApk(String filePath) async {
    if (!Platform.isAndroid) {
      throw const UpdateException('Установка обновлений поддерживается только на Android');
    }
    final result = await _channel.invokeMethod<String>(
      'installApk',
      {'path': filePath},
    );
    if (result == 'permission_required') {
      return const ApkInstallResult(started: false, permissionRequired: true);
    }
    if (result != 'started') {
      throw const UpdateException('Не удалось запустить установщик обновления');
    }
    return const ApkInstallResult(started: true);
  }
}

class UpdateException implements Exception {
  const UpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Преобразовать ответ GitHub Releases в [AppUpdateInfo], если доступна
/// версия новее [currentVersion].
AppUpdateInfo? parseReleaseUpdate(
  Map<String, dynamic> release,
  String currentVersion,
) {
  final tagName = (release['tag_name'] ?? '').toString().trim();
  final version = normalizeVersion(tagName);
  if (version.isEmpty || !isVersionNewer(version, currentVersion)) {
    return null;
  }

  final rawAssets = release['assets'];
  if (rawAssets is! List) return null;
  Map<String, dynamic>? apkAsset;
  for (final item in rawAssets) {
    if (item is! Map) continue;
    final asset = Map<String, dynamic>.from(item);
    final name = (asset['name'] ?? '').toString();
    if (name == AppUpdateService.apkAssetName) {
      apkAsset = asset;
      break;
    }
    if (apkAsset == null && name.toLowerCase().endsWith('.apk')) {
      apkAsset = asset;
    }
  }
  if (apkAsset == null) return null;
  final downloadUrl = (apkAsset['browser_download_url'] ?? '').toString();
  if (downloadUrl.isEmpty) return null;
  final sizeRaw = apkAsset['size'];
  final sizeBytes = sizeRaw is num ? sizeRaw.toInt() : int.tryParse('$sizeRaw');
  final body = release['body']?.toString().trim();

  return AppUpdateInfo(
    version: version,
    tagName: tagName,
    downloadUrl: downloadUrl,
    releaseNotes: (body == null || body.isEmpty) ? null : body,
    sizeBytes: sizeBytes,
  );
}

/// Убрать префикс `v` у тега и отбросить метаданные сборки/предрелиза.
String normalizeVersion(String raw) {
  var value = raw.trim();
  if (value.startsWith('v') || value.startsWith('V')) {
    value = value.substring(1);
  }
  final cut = value.indexOf(RegExp(r'[+-]'));
  if (cut >= 0) value = value.substring(0, cut);
  return value;
}

/// Сравнить две версии по числовым компонентам. Возвращает -1/0/1.
int compareVersions(String a, String b) {
  final pa = _versionParts(a);
  final pb = _versionParts(b);
  final length = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < length; i++) {
    final va = i < pa.length ? pa[i] : 0;
    final vb = i < pb.length ? pb[i] : 0;
    if (va != vb) return va.compareTo(vb);
  }
  return 0;
}

bool isVersionNewer(String candidate, String current) =>
    compareVersions(candidate, current) > 0;

List<int> _versionParts(String version) {
  final normalized = normalizeVersion(version);
  if (normalized.isEmpty) return const [0];
  return normalized
      .split('.')
      .map((part) => int.tryParse(RegExp(r'^\d+').stringMatch(part) ?? '') ?? 0)
      .toList();
}
