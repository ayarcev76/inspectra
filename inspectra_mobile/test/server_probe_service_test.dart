import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/config/app_config.dart';
import 'package:inspectra_mobile/core/network/connectivity_service.dart';
import 'package:inspectra_mobile/core/network/server_probe_service.dart';

class _FakeProbeAdapter implements HttpClientAdapter {
  _FakeProbeAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;
  final List<String> requested = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requested.add(options.uri.toString());
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _healthResponse(int statusCode) => ResponseBody.fromString(
  '{"status":"ok","database":"ok"}',
  statusCode,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Future<ResponseBody> _fail(RequestOptions options) async {
  throw DioException(
    requestOptions: options,
    type: DioExceptionType.connectionError,
    message: 'Нет соединения',
  );
}

bool _matchesServer(RequestOptions options, String baseUrl) {
  final expected = Uri.parse(baseUrl);
  return options.uri.host == expected.host &&
      options.uri.port == expected.port &&
      options.uri.path == '/health';
}

void main() {
  const storage = FlutterSecureStorage();
  const knownUrls = [
    'http://10.0.2.2:8000/api/v1',
    'http://10.0.0.2:8000/api/v1',
  ];

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    AppConfig.baseUrl.value = knownUrls.first;
  });

  test('production-сервер указан первым в списке разрешённых', () {
    expect(AppConfig.allowedServerUrls.first, 'https://inspectra.tech/api/v1');
    expect(
      AppConfig.isAllowedServerUrl('https://inspectra.tech/api/v1'),
      isTrue,
    );
  });

  test(
    'выбирает первый живой сервер, сохраняет адрес и переиспользует его',
    () async {
      final adapter = _FakeProbeAdapter((options) async {
        if (_matchesServer(options, knownUrls[0])) {
          return _healthResponse(503);
        }
        if (_matchesServer(options, knownUrls[1])) {
          return _healthResponse(200);
        }
        return _healthResponse(200);
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final probe = ServerProbeService(
        dio: dio,
        storage: storage,
        knownUrls: knownUrls,
      );

      final result = await probe.probe();

      expect(result, knownUrls[1]);
      expect(AppConfig.baseUrl.value, knownUrls[1]);
      expect(adapter.requested, hasLength(2));
      expect(adapter.requested.first, contains('/health'));
      expect(
        await storage.read(key: AppConfig.savedServerUrlKey),
        knownUrls[1],
      );

      // Сервер уже подтверждён живым — повторный сетевой прозвон не нужен.
      expect(await probe.probe(), knownUrls[1]);
      expect(adapter.requested, hasLength(2));
    },
  );

  test(
    'сервер с ответом health без status=ok не считается доступным',
    () async {
      final adapter = _FakeProbeAdapter((options) async {
        return ResponseBody.fromString(
          '{"status":"degraded"}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final probe = ServerProbeService(
        dio: dio,
        storage: storage,
        knownUrls: const ['http://10.0.2.2:8000/api/v1'],
      );

      expect(await probe.probe(), isNull);
    },
  );

  test(
    'параллельные probe объединяются в один прозвон (single-flight)',
    () async {
      final completer = Completer<ResponseBody>();
      final adapter = _FakeProbeAdapter((_) => completer.future);
      final dio = Dio()..httpClientAdapter = adapter;
      final probe = ServerProbeService(
        dio: dio,
        storage: storage,
        knownUrls: const ['http://10.0.2.2:8000/api/v1'],
      );

      final first = probe.probe();
      final second = probe.probe();
      expect(identical(first, second), isTrue);

      completer.complete(_healthResponse(200));
      expect(await first, 'http://10.0.2.2:8000/api/v1');
      expect(await second, 'http://10.0.2.2:8000/api/v1');
      expect(adapter.requested, hasLength(1));
    },
  );

  test(
    'сохранённый адрес проверяется первым, forceFullScan находит новый',
    () async {
      const saved = 'http://192.168.1.50:8000/api/v1';
      await storage.write(key: AppConfig.savedServerUrlKey, value: saved);

    var liveUrl = '';
    final adapter = _FakeProbeAdapter((options) async {
        if (liveUrl.isNotEmpty && _matchesServer(options, liveUrl)) {
          return _healthResponse(200);
        }
        return _fail(options);
      });
      final dio = Dio()..httpClientAdapter = adapter;
      final probe = ServerProbeService(
        dio: dio,
        storage: storage,
        knownUrls: knownUrls,
      );

      expect(await probe.probe(), isNull);
      expect(AppConfig.baseUrl.value, saved);
      expect(adapter.requested, hasLength(1 + knownUrls.length));
      expect(adapter.requested.first, contains(Uri.parse(saved).host));

      liveUrl = knownUrls[0];
      final result = await probe.probe(forceFullScan: true);

      expect(result, liveUrl);
      expect(AppConfig.baseUrl.value, liveUrl);
      expect(await storage.read(key: AppConfig.savedServerUrlKey), liveUrl);
    },
  );

  test('прозвон прекращается по короткому таймауту', () async {
    final pending = Completer<ResponseBody>();
    final adapter = _FakeProbeAdapter((_) => pending.future);
    final dio = Dio()..httpClientAdapter = adapter;
    final probe = ServerProbeService(
      dio: dio,
      storage: storage,
      knownUrls: knownUrls,
      timeout: const Duration(milliseconds: 30),
    );

    final stopwatch = Stopwatch()..start();
    final result = await probe.probe();
    stopwatch.stop();

    expect(result, isNull);
    expect(adapter.requested, hasLength(knownUrls.length));
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
  });

  test('учитывает транспорт и отмечает доступность сервера', () async {
    final connectivity = ConnectivityService();
    addTearDown(connectivity.dispose);
    final adapter = _FakeProbeAdapter((_) async => _healthResponse(200));
    final dio = Dio()..httpClientAdapter = adapter;
    final probe = ServerProbeService(
      dio: dio,
      storage: storage,
      connectivity: connectivity,
      knownUrls: const ['http://10.0.2.2:8000/api/v1'],
    );

    // Транспорт ещё не подтверждён — сетевой прозвон не выполняется.
    expect(await probe.probe(), isNull);
    expect(adapter.requested, isEmpty);
    expect(connectivity.online, isFalse);

    connectivity.setTransportOnlineForTests(true);
    expect(await probe.probe(), isNotNull);
    expect(connectivity.serverReachable, isTrue);
    expect(connectivity.online, isTrue);

    connectivity.setTransportOnlineForTests(false);
    expect(connectivity.online, isFalse);
    expect(connectivity.serverReachable, isFalse);
  });

  test('сканирует подсеть /24, если известные адреса недоступны', () async {
    final connectivity = ConnectivityService();
    addTearDown(connectivity.dispose);
    connectivity.setTransportOnlineForTests(true);

    const foundUrl = 'http://192.168.1.42:8000/api/v1';
    final adapter = _FakeProbeAdapter((options) async {
      if (_matchesServer(options, foundUrl)) {
        return _healthResponse(200);
      }
      return _fail(options);
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final hosts = [
      for (var i = 1; i <= 254; i++)
        if (i != 7) '192.168.1.$i',
    ];
    final probe = ServerProbeService(
      dio: dio,
      storage: storage,
      connectivity: connectivity,
      knownUrls: const ['http://10.0.2.2:8000/api/v1'],
      scanTimeout: const Duration(milliseconds: 50),
      scanConcurrency: 8,
      subnetHostsProvider: () async => hosts,
    );

    final searchingStates = <bool>[];
    connectivity.addListener(() => searchingStates.add(connectivity.searching));

    final result = await probe.probe();

    expect(result, foundUrl);
    expect(AppConfig.baseUrl.value, foundUrl);
    expect(connectivity.serverReachable, isTrue);
    expect(connectivity.searching, isFalse);
    expect(searchingStates, contains(true));
    expect(await storage.read(key: AppConfig.savedServerUrlKey), foundUrl);
  });

  test('если сервер не найден даже сканированием — офлайн-режим', () async {
    final connectivity = ConnectivityService();
    addTearDown(connectivity.dispose);
    connectivity.setTransportOnlineForTests(true);

    final adapter = _FakeProbeAdapter(_fail);
    final dio = Dio()..httpClientAdapter = adapter;
    final probe = ServerProbeService(
      dio: dio,
      storage: storage,
      connectivity: connectivity,
      knownUrls: const ['http://10.0.2.2:8000/api/v1'],
      scanTimeout: const Duration(milliseconds: 20),
      scanConcurrency: 4,
      subnetHostsProvider: () async => ['192.168.1.2', '192.168.1.3'],
    );

    expect(await probe.probe(), isNull);
    expect(connectivity.serverReachable, isFalse);
    expect(connectivity.searching, isFalse);
    expect(connectivity.online, isFalse);
  });

  test('сканирует подсеть в режиме точки доступа (мобильный транспорт)',
      () async {
    final connectivity = ConnectivityService();
    addTearDown(connectivity.dispose);
    // Телефон раздаёт Wi-Fi: активный транспорт Android может считаться
    // мобильным интернетом, но локальный hotspot-интерфейс существует.
    connectivity.setTransportOnlineForTests(true);

    const foundUrl = 'http://192.168.43.42:8000/api/v1';
    final adapter = _FakeProbeAdapter((options) async {
      if (_matchesServer(options, foundUrl)) {
        return _healthResponse(200);
      }
      return _fail(options);
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final probe = ServerProbeService(
      dio: dio,
      storage: storage,
      connectivity: connectivity,
      knownUrls: const ['http://10.0.2.2:8000/api/v1'],
      scanTimeout: const Duration(milliseconds: 50),
      scanConcurrency: 4,
      subnetHostsProvider: () async => ['192.168.43.2', '192.168.43.42'],
    );

    expect(await probe.probe(), foundUrl);
    expect(connectivity.serverReachable, isTrue);
    expect(await storage.read(key: AppConfig.savedServerUrlKey), foundUrl);
  });
}
