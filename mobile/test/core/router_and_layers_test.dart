import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/core/config/app_config.dart';
import 'package:stampgo/core/theme/stampgo_tokens.dart';
import 'package:stampgo/main.dart';

void main() {
  testWidgets(
    'cold start renders S01 without blank screen and navigates S01-S06',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final config = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');
      await tester.pumpWidget(StampGoApp(config: config));
      await tester.pumpAndSettle();

      // S01 sin sesión: formulario real de acceso (STG-11), sin atajo falso.
      expect(find.text('S01 · Acceso StampGo'), findsOneWidget);
      expect(find.byKey(const Key('emailField')), findsOneWidget);
      expect(find.byKey(const Key('passwordField')), findsOneWidget);
      expect(find.text('Continuar a S02 · Eventos'), findsNothing);

      // Con sesión restaurada (arranque en frío P04) se entra directo a S02.
      await tester.pumpWidget(
        StampGoApp(config: config, initialAuthenticated: true),
      );
      await tester.pumpAndSettle();
      expect(find.text('S02 · Eventos'), findsOneWidget);

      // S02 -> S03 -> S06 -> S02
      await tester.tap(find.text('S03 · Crear / Administrar Evento'));
      await tester.pumpAndSettle();
      expect(find.text('S03 · Administrar Evento'), findsOneWidget);

      await tester.tap(find.text('Abrir S06 · Escáner Check-in'));
      await tester.pumpAndSettle();
      expect(find.text('S06 · Escáner Check-in'), findsOneWidget);

      await tester.tap(find.text('Volver a S02 · Eventos'));
      await tester.pumpAndSettle();
      expect(find.text('S02 · Eventos'), findsOneWidget);

      // S02 -> S04 -> S05 -> S02
      await tester.tap(find.text('S04 · Detalle y Pago Simulado'));
      await tester.pumpAndSettle();
      expect(find.text('S04 · Detalle del Evento'), findsOneWidget);

      await tester.tap(find.text('Ir a S05 · Mis Tickets'));
      await tester.pumpAndSettle();
      expect(find.text('S05 · Mis Tickets'), findsOneWidget);

      await tester.tap(find.text('Volver a S02 · Eventos'));
      await tester.pumpAndSettle();
      expect(find.text('S02 · Eventos'), findsOneWidget);

      // Minimum touch target check (>= 48 dp)
      final primaryBtn = tester.getSize(find.byType(FilledButton).first);
      expect(
        primaryBtn.height,
        greaterThanOrEqualTo(StampGoMetrics.minTouchTarget),
      );
    },
  );

  testWidgets('missing API_BASE_URL shows controlled warning banner', (
    tester,
  ) async {
    final config = AppConfig.fromRaw('');
    await tester.pumpWidget(StampGoApp(config: config));
    await tester.pumpAndSettle();

    expect(find.textContaining('API_BASE_URL no configurada'), findsOneWidget);
  });
}
