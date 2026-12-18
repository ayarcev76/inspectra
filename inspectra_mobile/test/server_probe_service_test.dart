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
      '{}',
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

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    AppConfig.baseUrl.value = AppConfig.allowedServerUrls.first;
  });

  test('выбирает первый живой сервер, сохраняет адрес и переиспользует его',
      () async {
    final adapter = _FakeProbeAdapter((options) async {
      if (_matchesServer(options, AppConfig.allowedServerUrls[0])) {
        return _healthResponse(503);
      }
      if (_matchesServer(options, AppConfig.allowedServerUrls[1])) {
        return _healthResponse(200);
      }
      return _healthResponse(200);
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final probe = ServerProbeService(dio: dio, storage: storage);

    final result = await probe.probe();

    expect(result, AppConfig.allowedServerUrls[1]);
    expect(AppConfig.baseUrl.value, AppConfig.allowedServerUrls[1]);
    expect(adapter.requested, hasLength(2));
    expect(adapter.requested.first, contains('/health'));
    expect(
      await storage.read(key: AppConfig.savedServerUrlKey),
      AppConfig.allowedServerUrls[1],
    );

    // Сервер уже подтверждён живым — повторный сетевой прозвон не нужен.
    expect(await probe.probe(), AppConfig.allowedServerUrls[1]);
    expect(adapter.requested, hasLength(2));
  });

  test('параллельные probe объединяются в один прозвон (single-flight)',
      () async {
    final completer = Completer<ResponseBody>();
    final adapter = _FakeProbeAdapter((_) => completer.future);
    final dio = Dio()..httpClientAdapter = adapter;
    final probe = ServerProbeService(dio: dio, storage: storage);

    final first = probe.probe();
    final second = probe.probe();
    expect(identical(first, second), isTrue);

    completer.complete(_healthResponse(200));
    expect(await first, AppConfig.allowedServerUrls.first);
    expect(await second, AppConfig.allowedServerUrls.first);
    expect(adapter.requested, hasLength(1));
  });

  test('сохранённый адрес проверяется первым, forceFullScan находит новый',
      () async {
    final saved = AppConfig.allowedServerUrls[2];
    await storage.write(key: AppConfig.savedServerUrlKey, value: saved);

    var liveUrl = '';
    final adapter = _FakeProbeAdapter((options) async {
      if (liveUrl.isNotEmpty && _matchesServer(options, liveUrl)) {
        return _healthResponse(200);
      }
      return _fail(options);
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final probe = ServerProbeService(dio: dio, storage: storage);

    expect(await probe.probe(), isNull);
    expect(AppConfig.baseUrl.value, saved);
    expect(adapter.requested, hasLength(3));
    expect(
      adapter.requested.first,
      contains(Uri.parse(saved).host),
    );

    liveUrl = AppConfig.allowedServerUrls[1];
    final result = await probe.probe(forceFullScan: true);

    expect(result, liveUrl);
    expect(AppConfig.baseUrl.value, liveUrl);
    expect(
      await storage.read(key: AppConfig.savedServerUrlKey),
      liveUrl,
    );
  });

  test('прозвон прекращается по короткому таймауту', () async {
    final pending = Completer<ResponseBody>();
    final adapter = _FakeProbeAdapter((_) => pending.future);
    final dio = Dio()..httpClientAdapter = adapter;
    final probe = ServerProbeService(
      dio: dio,
      storage: storage,
      timeout: const Duration(milliseconds: 30),
    );

    final stopwatch = Stopwatch()..start();
    final result = await probe.probe();
    stopwatch.stop();

    expect(result, isNull);
    expect(adapter.requested, hasLength(3));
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
}
