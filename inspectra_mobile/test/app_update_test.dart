import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/update/update_service.dart';

void main() {
  group('сравнение версий', () {
    test('определяет более новую версию', () {
      expect(isVersionNewer('3.2.0', '3.1.1'), isTrue);
      expect(isVersionNewer('v3.2.0', '3.1.1'), isTrue);
      expect(isVersionNewer('3.10.0', '3.9.9'), isTrue);
      expect(isVersionNewer('3.1.1', '3.1.1'), isFalse);
      expect(isVersionNewer('3.1.0', '3.1.1'), isFalse);
      expect(compareVersions('3.1.1+14', '3.1.1'), 0);
    });
  });

  group('разбор GitHub-релиза', () {
    final release = {
      'tag_name': 'v3.2.0',
      'body': 'Описание изменений',
      'assets': [
        {
          'name': 'other-asset.zip',
          'browser_download_url': 'https://example.com/other.zip',
          'size': 10,
        },
        {
          'name': 'inspectra-mobile.apk',
          'browser_download_url': 'https://example.com/inspectra-mobile.apk',
          'size': 123456,
        },
      ],
    };

    test('возвращает обновление с APK-ассетом', () {
      final info = parseReleaseUpdate(release, '3.1.1');
      expect(info, isNotNull);
      expect(info!.version, '3.2.0');
      expect(info.tagName, 'v3.2.0');
      expect(info.downloadUrl, 'https://example.com/inspectra-mobile.apk');
      expect(info.releaseNotes, 'Описание изменений');
      expect(info.sizeBytes, 123456);
    });

    test('не предлагает ту же или старую версию', () {
      expect(parseReleaseUpdate(release, '3.2.0'), isNull);
      expect(parseReleaseUpdate(release, '3.3.0'), isNull);
    });

    test('ищет любой APK-ассет и игнорирует релиз без APK', () {
      final fallback = {
        ...release,
        'assets': [
          {
            'name': 'app-release.apk',
            'browser_download_url': 'https://example.com/app-release.apk',
            'size': 5,
          },
        ],
      };
      expect(parseReleaseUpdate(fallback, '3.1.1')?.downloadUrl,
          'https://example.com/app-release.apk');
      expect(
        parseReleaseUpdate({...release, 'assets': []}, '3.1.1'),
        isNull,
      );
    });
  });
}
