import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';

void main() {
  group('ConnectivityProbe.check', () {
    test('no network interface → OFFLINE_NO_NETWORK, health never probed',
        () async {
      var healthCalls = 0;
      final probe = ConnectivityProbe(
        hasNetworkInterface: () async => false,
        healthProbe: () async {
          healthCalls++;
          return true;
        },
      );
      expect(await probe.check(), StampGoConnectivity.offlineNoNetwork);
      expect(healthCalls, 0);
    });

    test('network + healthy server → ONLINE', () async {
      final probe = ConnectivityProbe(
        hasNetworkInterface: () async => true,
        healthProbe: () async => true,
      );
      expect(await probe.check(), StampGoConnectivity.online);
    });

    test('network + server down/timeout → REMOTE_UNAVAILABLE (P09)',
        () async {
      final down = ConnectivityProbe(
        hasNetworkInterface: () async => true,
        healthProbe: () async => false,
      );
      expect(await down.check(), StampGoConnectivity.remoteUnavailable);

      final throwing = ConnectivityProbe(
        hasNetworkInterface: () async => true,
        healthProbe: () async => throw TimeoutException('4s probe'),
      );
      expect(await throwing.check(), StampGoConnectivity.remoteUnavailable);
    });
  });

  group('ConnectivityProbe.watch', () {
    test('reacts to network loss and recovery without duplicates', () async {
      final changes = StreamController<bool>();
      var healthy = true;
      final probe = ConnectivityProbe(
        hasNetworkInterface: () async => true,
        healthProbe: () async => healthy,
        onNetworkChanged: () => changes.stream,
      );

      final states = <StampGoConnectivity>[];
      final subscription = probe.watch().listen(states.add);
      await pumpEventQueue();
      expect(states, [StampGoConnectivity.online]);

      // Airplane mode (P03): no network interface.
      changes.add(false);
      await pumpEventQueue();
      expect(states, [
        StampGoConnectivity.online,
        StampGoConnectivity.offlineNoNetwork,
      ]);

      // Same value again: suppressed, no duplicate emission.
      changes.add(false);
      await pumpEventQueue();
      expect(states.length, 2);

      // Network back but server still down (P09): distinct world.
      healthy = false;
      changes.add(true);
      await pumpEventQueue();
      expect(states.last, StampGoConnectivity.remoteUnavailable);

      // Server recovers (P10): back online on its own, no restart.
      healthy = true;
      changes.add(true);
      await pumpEventQueue();
      expect(states, [
        StampGoConnectivity.online,
        StampGoConnectivity.offlineNoNetwork,
        StampGoConnectivity.remoteUnavailable,
        StampGoConnectivity.online,
      ]);

      await changes.close();
      await subscription.cancel();
    });
  });

  test('the three worlds have distinct banner copy', () {
    expect(
      StampGoConnectivity.values.map((state) => state.bannerText).toSet(),
      {
        'En línea',
        'Sin conexión — Modo local',
        'Servidor no disponible',
      },
    );
  });
}
