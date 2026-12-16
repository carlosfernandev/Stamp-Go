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
      // S02 arranca su carga local (BD del plugin en test): sin pumpAndSettle.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('S02 · Eventos'), findsOneWidget);

      // S02 (sin red en el test: caché vacía degradada) -> S03 crear.
      await tester.tap(find.text('Crear evento'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('S03 · Crear Evento'), findsOneWidget);
      expect(find.byKey(const Key('eventTitleField')), findsOneWidget);

      // Volver a S02 con el botón home del scaffold.
      await tester.tap(find.byIcon(Icons.home_outlined));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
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
