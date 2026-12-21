import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/network/connectivity_service.dart';

void main() {
  test('эффективный онлайн требует транспорт и доступный сервер', () {
    final connectivity = ConnectivityService();
    addTearDown(connectivity.dispose);

    expect(connectivity.transportOnline, isFalse);
    expect(connectivity.serverReachable, isFalse);
    expect(connectivity.online, isFalse);
    expect(connectivity.offline, isTrue);

    connectivity.setTransportOnlineForTests(true);
    // Транспорт есть, но сервер ещё не подтверждён.
    expect(connectivity.online, isFalse);

    connectivity.markServerReachable();
    expect(connectivity.online, isTrue);
    expect(connectivity.offline, isFalse);

    connectivity.markServerUnreachable();
    expect(connectivity.online, isFalse);

    connectivity.markServerReachable();
    connectivity.setTransportOnlineForTests(false);
    expect(connectivity.online, isFalse);
    expect(connectivity.serverReachable, isFalse);
  });

  test('прогресс сканирования подсети и признак локальной сети', () {
    final connectivity = ConnectivityService();
    addTearDown(connectivity.dispose);

    connectivity.setTransportOnlineForTests(true, localNetwork: false);
    expect(connectivity.canScanSubnet, isFalse);

    connectivity.setTransportOnlineForTests(true, localNetwork: true);
    expect(connectivity.canScanSubnet, isTrue);

    connectivity.startServerScan(10);
    expect(connectivity.searching, isTrue);
    expect(connectivity.scanProgress, 0);

    connectivity.updateServerScan(5, 10);
    expect(connectivity.scanProgress, 0.5);

    connectivity.finishServerScan();
    expect(connectivity.searching, isFalse);
    expect(connectivity.scanProgress, 0);
    expect(connectivity.scanChecked, 0);
    expect(connectivity.scanTotal, 0);
  });
}
