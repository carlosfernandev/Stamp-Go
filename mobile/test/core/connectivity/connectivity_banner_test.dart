import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/core/config/app_config.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/theme/stampgo_theme.dart';
import 'package:stampgo/shared/widgets/connectivity_banner.dart';
import 'package:stampgo/shared/widgets/stampgo_scaffold.dart';

Widget _app(Widget child) {
  return MaterialApp(
    theme: buildStampGoTheme(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('P03 offline banner reads "Sin conexión — Modo local"',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(
      const ConnectivityBanner(
        status: StampGoConnectivity.offlineNoNetwork,
        lastSyncedAt: null,
      ),
    ));
    await tester.pump();

    expect(find.text('Sin conexión — Modo local'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off_outlined), findsOneWidget);
    expect(find.textContaining('Sin sincronización previa'), findsOneWidget);
    expect(find.text('Servidor no disponible'), findsNothing);
  });

  testWidgets('P09 remote-down banner is distinct from no-network',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(
      ConnectivityBanner(
        status: StampGoConnectivity.remoteUnavailable,
        lastSyncedAt: DateTime(2026, 12, 15, 10, 30),
      ),
    ));
    await tester.pump();

    expect(find.text('Servidor no disponible'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    expect(find.textContaining('2026-12-15 10:30'), findsOneWidget);
    expect(find.textContaining('Sin conexión'), findsNothing);
  });

  testWidgets('online banner shows the last-synchronized seal',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(
      ConnectivityBanner(
        status: StampGoConnectivity.online,
        lastSyncedAt: DateTime(2026, 12, 15, 18, 5),
      ),
    ));
    await tester.pump();

    expect(find.text('En línea'), findsOneWidget);
    expect(
      find.textContaining('Última actualización: 2026-12-15 18:05'),
      findsOneWidget,
    );
  });

  testWidgets('scaffold renders the banner only when a status is wired',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final config = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');

    await tester.pumpWidget(MaterialApp(
      theme: buildStampGoTheme(),
      home: StampGoScaffold(
        title: 'S02 · Eventos',
        config: config,
        body: const Text('Catálogo'),
      ),
    ));
    await tester.pump();
    expect(find.byType(ConnectivityBanner), findsNothing);

    await tester.pumpWidget(MaterialApp(
      theme: buildStampGoTheme(),
      home: StampGoScaffold(
        title: 'S02 · Eventos',
        config: config,
        connectivityStatus: StampGoConnectivity.offlineNoNetwork,
        body: const Text('Catálogo'),
      ),
    ));
    await tester.pump();
    expect(find.byType(ConnectivityBanner), findsOneWidget);
    expect(find.text('Sin conexión — Modo local'), findsOneWidget);
    expect(find.text('Catálogo'), findsOneWidget);
  });

  testWidgets('banner host reacts to probe transitions by itself (P10)',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var hasNetwork = false;
    final changes = StreamController<bool>.broadcast(sync: true);
    addTearDown(changes.close);
    final probe = ConnectivityProbe(
      hasNetworkInterface: () async => hasNetwork,
      healthProbe: () async => true,
      onNetworkChanged: () => changes.stream,
    );

    await tester.pumpWidget(_app(
      ConnectivityBannerHost(probe: probe),
    ));
    await tester.pump();
    expect(find.text('Sin conexión — Modo local'), findsOneWidget);

    hasNetwork = true;
    changes.add(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('En línea'), findsOneWidget);
  });
}
