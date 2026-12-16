import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/core/config/app_config.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/theme/stampgo_theme.dart';
import 'package:stampgo/features/checkin/domain/checkin_repository.dart';
import 'package:stampgo/features/checkin/presentation/s06_checkin_scanner_screen.dart';

class _FakeCheckinRepository implements CheckinRepository {
  int used = 0;
  int pending = 0;
  bool rosterDownloaded = true;
  final Set<String> _seen = {};

  static const _validCode =
      '{"v":1,"eventId":"evt-1","ticketId":"tkt-a","qrToken":"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"}';

  @override
  Future<ScanVerdict> scan({
    required String eventId,
    required String rawCode,
  }) async {
    if (rawCode != _validCode) {
      return const ScanVerdict(
        kind: ScanVerdictKind.invalid,
        reason: 'Este ticket no pertenece al padrón de este evento.',
      );
    }
    if (_seen.contains(rawCode)) {
      return ScanVerdict(
        kind: ScanVerdictKind.duplicate,
        attendeeName: 'Ana Uno',
        shortCode: 'STG-AAAAAA',
        checkedInAt: DateTime(2026, 12, 20, 21, 14, 3),
        reason: 'Este ticket ya fue utilizado.',
      );
    }
    _seen.add(rawCode);
    used++;
    pending++;
    return ScanVerdict(
      kind: ScanVerdictKind.valid,
      attendeeName: 'Ana Uno',
      shortCode: 'STG-AAAAAA',
      checkedInAt: DateTime(2026, 12, 20, 21, 14, 3),
    );
  }

  @override
  Future<RosterStats> rosterStats(String eventId) async => RosterStats(
    total: rosterDownloaded ? 2 : 0,
    used: used,
    pendingSync: pending,
  );

  @override
  Future<SyncOutcome> syncPending(String eventId) async {
    final applied = pending;
    pending = 0;
    return SyncOutcome(
      applied: applied,
      alreadyProcessed: 0,
      rejected: 0,
      connectivity: StampGoConnectivity.online,
    );
  }
}

Widget _scannerPlaceholder(
  BuildContext context,
  void Function(String rawCode) onCode,
) {
  return Container(
    color: Colors.black,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FilledButton(
          onPressed: () => onCode(_FakeCheckinRepository._validCode),
          child: const Text('Simular QR válido'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => onCode('codigo-basura'),
          child: const Text('Simular QR inválido'),
        ),
      ],
    ),
  );
}

Future<void> _pump(WidgetTester tester, _FakeCheckinRepository repo) async {
  await tester.binding.setSurfaceSize(const Size(360, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final config = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');
  await tester.pumpWidget(
    MaterialApp(
      theme: buildStampGoTheme(),
      home: S06CheckinScannerScreen(
        config: config,
        eventId: 'evt-1',
        repository: repo,
        scannerBuilder: _scannerPlaceholder,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('valid scan shows INGRESO VÁLIDO and updates counters', (
    tester,
  ) async {
    final repo = _FakeCheckinRepository();
    await _pump(tester, repo);

    expect(find.text('Ingresados: 0/2'), findsOneWidget);
    await tester.tap(find.text('Simular QR válido'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('INGRESO VÁLIDO'), findsOneWidget);
    expect(find.text('Ana Uno'), findsOneWidget);
    expect(find.text('Ingresados: 1/2'), findsOneWidget);
    expect(find.textContaining('Pendientes sync: 1'), findsOneWidget);
  });

  testWidgets('second scan shows TICKET YA UTILIZADO with first time (D01)', (
    tester,
  ) async {
    final repo = _FakeCheckinRepository();
    await _pump(tester, repo);

    await tester.tap(find.text('Simular QR válido'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Simular QR válido'));
    await tester.tap(find.text('Simular QR válido'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('TICKET YA UTILIZADO'), findsOneWidget);
    expect(find.textContaining('Primer ingreso: 21:14:03'), findsOneWidget);
    expect(find.text('Ingresados: 1/2'), findsOneWidget);
  });

  testWidgets('invalid code shows TICKET INVÁLIDO and counters unchanged', (
    tester,
  ) async {
    final repo = _FakeCheckinRepository();
    await _pump(tester, repo);

    await tester.tap(find.text('Simular QR inválido'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('TICKET INVÁLIDO'), findsOneWidget);
    expect(find.text('Ingresados: 0/2'), findsOneWidget);
    expect(find.textContaining('Pendientes sync: 0'), findsOneWidget);
  });

  testWidgets('sync button drains the pending queue', (tester) async {
    final repo = _FakeCheckinRepository();
    await _pump(tester, repo);

    await tester.tap(find.text('Simular QR válido'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.ensureVisible(find.text('Sincronizar ahora'));
    await tester.tap(find.text('Sincronizar ahora'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Pendientes sync: 0'), findsOneWidget);
    expect(find.textContaining('Sincronizados: 1'), findsOneWidget);
  });

  testWidgets('without a downloaded roster S06 refuses to invent verdicts', (
    tester,
  ) async {
    final repo = _FakeCheckinRepository()..rosterDownloaded = false;
    await _pump(tester, repo);

    expect(find.textContaining('Sin padrón descargado'), findsOneWidget);
    expect(find.text('Simular QR válido'), findsNothing);
  });
}
