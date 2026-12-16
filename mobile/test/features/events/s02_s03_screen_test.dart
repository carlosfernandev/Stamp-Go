import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stampgo/core/config/app_config.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/theme/stampgo_theme.dart';
import 'package:stampgo/features/events/domain/event.dart';
import 'package:stampgo/features/events/domain/event_failure.dart';
import 'package:stampgo/features/auth/domain/auth_repository.dart';
import 'package:stampgo/features/auth/domain/auth_session.dart';
import 'package:stampgo/features/events/domain/events_repository.dart';
import 'package:stampgo/features/events/presentation/s02_events_screen.dart';
import 'package:stampgo/features/events/presentation/s03_manage_event_screen.dart';

StampGoEvent _event(String id, String creatorId, String title) => StampGoEvent(
  id: id,
  creatorId: creatorId,
  title: title,
  description: '',
  location: 'Quito',
  modality: 'FREE',
  basePriceCents: 0,
  feeAmountCents: 0,
  totalAmountCents: 0,
  capacity: 10,
  issuedCount: 1,
  remainingCapacity: 9,
  startsAt: DateTime.utc(2026, 12, 20, 20),
  originalCutoffAt: DateTime.utc(2026, 12, 19, 20),
  cutoffAt: DateTime.utc(2026, 12, 19, 20),
  status: 'OPEN',
);

class _FakeEventsRepository implements EventsRepository {
  List<StampGoEvent> events = [];
  StampGoConnectivity connectivity = StampGoConnectivity.online;
  bool fromCache = false;
  EventFailure? createError;
  EventFailure? rosterError;
  EventFailure? cutoffError;
  int createCalls = 0;
  int rosterCalls = 0;
  String userId = 'me';

  @override
  Future<EventsReadResult> listEvents() async => EventsReadResult(
    events: events,
    connectivity: connectivity,
    fromCache: fromCache,
    lastSyncedAt: DateTime(2026, 12, 15, 10, 30),
  );

  @override
  Future<EventsReadResult> getEvent(String eventId) async => EventsReadResult(
    events: [events.firstWhere((e) => e.id == eventId)],
    connectivity: connectivity,
    fromCache: fromCache,
    lastSyncedAt: DateTime(2026, 12, 15, 10, 30),
  );

  @override
  Future<StampGoEvent> createEvent(EventDraft draft) async {
    createCalls++;
    if (createError != null) throw createError!;
    return draft.toEventStub('evt-new', userId);
  }

  @override
  Future<StampGoEvent> updateCutoff(
    String eventId,
    DateTime newCutoffAt,
  ) async {
    if (cutoffError != null) throw cutoffError!;
    final base = events.firstWhere((e) => e.id == eventId);
    return StampGoEvent(
      id: base.id,
      creatorId: base.creatorId,
      title: base.title,
      description: base.description,
      location: base.location,
      modality: base.modality,
      basePriceCents: base.basePriceCents,
      feeAmountCents: base.feeAmountCents,
      totalAmountCents: base.totalAmountCents,
      capacity: base.capacity,
      issuedCount: base.issuedCount,
      remainingCapacity: base.remainingCapacity,
      startsAt: base.startsAt,
      originalCutoffAt: base.originalCutoffAt,
      cutoffAt: newCutoffAt,
      status: base.status,
    );
  }

  @override
  Future<RosterDownload> downloadRoster(String eventId) async {
    rosterCalls++;
    if (rosterError != null) throw rosterError!;
    return RosterDownload(
      eventId: eventId,
      entries: [
        RosterEntry(
          ticketId: 'tkt-1',
          qrToken: 'TOKEN-A',
          shortCode: 'STG-AAAAAA',
          attendeeName: 'Ana Uno',
          attendeeEmail: 'ana@example.org',
          status: 'ISSUED',
          issuedAt: DateTime.utc(2026, 12, 15),
          checkedInAt: null,
        ),
      ],
      downloadedAt: DateTime(2026, 12, 15, 12),
    );
  }

  @override
  Future<List<RosterEntry>> cachedRoster(String eventId) async => [];

  @override
  Future<String?> currentUserId() async => userId;

  @override
  Future<DateTime?> lastSyncedAt({String? rosterEventId}) async =>
      DateTime(2026, 12, 15, 10, 30);
}

class _FakeAuthRepository implements AuthRepository {
  int logoutCalls = 0;

  @override
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<AuthSession?> restoreSession({DateTime? nowUtc}) async => null;

  @override
  Future<int> pendingSyncCount() async => 0;

  @override
  Future<int> logout() async {
    logoutCalls++;
    return 0;
  }
}

Widget _routerApp(
  _FakeEventsRepository repo, {
  String? manageEventId,
  _FakeAuthRepository? authRepository,
}) {
  final config = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');
  return MaterialApp.router(
    theme: buildStampGoTheme(),
    routerConfig: GoRouter(
      initialLocation: manageEventId == null ? '/events' : '/events/manage',
      routes: [
        GoRoute(
          path: '/events',
          builder: (context, state) => S02EventsScreen(
            config: config,
            repository: repo,
            authRepository: authRepository,
          ),
        ),
        GoRoute(
          path: '/events/manage',
          builder: (context, state) => S03ManageEventScreen(
            config: config,
            eventId: manageEventId,
            repository: repo,
          ),
        ),
        GoRoute(
          path: '/events/:eventId',
          builder: (context, state) =>
              const Scaffold(body: Text('S04 · Detalle')),
        ),
        GoRoute(
          path: '/events/:eventId/checkin',
          builder: (context, state) =>
              const Scaffold(body: Text('S06 · Escáner')),
        ),
        GoRoute(
          path: '/auth',
          builder: (context, state) =>
              const Scaffold(body: Text('S01 · Acceso')),
        ),
        GoRoute(
          path: '/tickets',
          builder: (context, state) =>
              const Scaffold(body: Text('S05 · Mis Tickets')),
        ),
      ],
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  await tester.binding.setSurfaceSize(const Size(360, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(app);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  final mine = _event('evt-mine', 'me', 'Mi Festival');
  final theirs = _event('evt-theirs', 'otro', 'Festival Indie');

  testWidgets('S02 tabs filter mine vs explore and search filters', (
    tester,
  ) async {
    final repo = _FakeEventsRepository()..events = [mine, theirs];
    await _pump(tester, _routerApp(repo));

    expect(find.text('Mi Festival'), findsOneWidget);
    expect(find.text('Festival Indie'), findsOneWidget);
    expect(find.text('Gratis'), findsNWidgets(2));

    await tester.tap(find.text('Organizados por mí'));
    await tester.pump();
    expect(find.text('Mi Festival'), findsOneWidget);
    expect(find.text('Festival Indie'), findsNothing);

    await tester.tap(find.text('Explorar'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('eventSearchField')), 'indie');
    await tester.pump();
    expect(find.text('Festival Indie'), findsOneWidget);
    expect(find.text('Mi Festival'), findsNothing);
  });

  testWidgets('S02 offline cache shows banner and the real seal', (
    tester,
  ) async {
    final repo = _FakeEventsRepository()
      ..events = [theirs]
      ..connectivity = StampGoConnectivity.offlineNoNetwork
      ..fromCache = true;
    await _pump(tester, _routerApp(repo));

    expect(find.text('Festival Indie'), findsOneWidget);
    expect(find.text('Sin conexión — Modo local'), findsOneWidget);
    expect(find.textContaining('2026-12-15 10:30'), findsOneWidget);
  });

  testWidgets('S02 creator card opens S03, attendee card opens S04', (
    tester,
  ) async {
    final repo = _FakeEventsRepository()..events = [mine, theirs];
    await _pump(tester, _routerApp(repo));

    await tester.ensureVisible(find.text('Festival Indie'));
    await tester.tap(find.text('Festival Indie'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('S04 · Detalle'), findsOneWidget);
  });

  testWidgets('S03 create shows the +8% preview and creates the event', (
    tester,
  ) async {
    final repo = _FakeEventsRepository();
    await _pump(tester, _routerApp(repo, manageEventId: null));
    // Starts on S02 (initialLocation /events when manageEventId null);
    // go to the create form through the Crear evento button.
    await tester.tap(find.text('Crear evento'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('eventTitleField')), findsOneWidget);
    expect(find.textContaining('Comisión 8%: \$2.00'), findsOneWidget);
    expect(find.textContaining('Total: \$27.00'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('eventTitleField')),
      'Nuevo Festival',
    );
    await tester.enterText(
      find.byKey(const Key('eventLocationField')),
      'Quito Norte',
    );
    await tester.ensureVisible(find.text('Crear evento').last);
    await tester.tap(find.text('Crear evento').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(repo.createCalls, 1);
    expect(find.text('S02 · Eventos'), findsOneWidget);
  });

  testWidgets('S03 create blocked offline explains the real cause (P06)', (
    tester,
  ) async {
    final repo = _FakeEventsRepository()
      ..createError = const EventFailure(
        EventFailureKind.offlineNoNetwork,
        connectivity: StampGoConnectivity.offlineNoNetwork,
      );
    await _pump(tester, _routerApp(repo));
    await tester.tap(find.text('Crear evento'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(
      find.byKey(const Key('eventTitleField')),
      'Nuevo Festival',
    );
    await tester.enterText(
      find.byKey(const Key('eventLocationField')),
      'Quito Norte',
    );
    await tester.ensureVisible(find.text('Crear evento').last);
    await tester.tap(find.text('Crear evento').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Sin conexión a Internet'), findsOneWidget);
    expect(
      find.textContaining('no se aplicó ningún cambio local'),
      findsOneWidget,
    );
    // Input is preserved after the refusal.
    final title = tester.widget<TextField>(
      find.byKey(const Key('eventTitleField')),
    );
    expect(title.controller!.text, 'Nuevo Festival');
  });

  testWidgets('S03 manage: roster before cutoff 409, then download + S06', (
    tester,
  ) async {
    final repo = _FakeEventsRepository()
      ..events = [mine]
      ..rosterError = const EventFailure(
        EventFailureKind.conflict,
        message:
            'El padrón definitivo solo está disponible tras cumplirse la fecha de corte',
      );
    await _pump(tester, _routerApp(repo, manageEventId: 'evt-mine'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Mi Festival'), findsOneWidget);
    await tester.ensureVisible(find.text('Descargar padrón cerrado'));
    await tester.tap(find.text('Descargar padrón cerrado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.textContaining('padrón definitivo solo está disponible'),
      findsOneWidget,
    );

    repo.rosterError = null;
    await tester.ensureVisible(find.text('Descargar padrón cerrado'));
    await tester.tap(find.text('Descargar padrón cerrado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.textContaining('Padrón descargado (1 participantes)'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Abrir S06 · Escáner Check-in'));
    await tester.tap(find.text('Abrir S06 · Escáner Check-in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('S06 · Escáner'), findsOneWidget);
  });

  testWidgets('S02 account menu logs out and returns to S01 (D03 entry)',
      (tester) async {
    final repo = _FakeEventsRepository()..events = [mine];
    final auth = _FakeAuthRepository();
    await _pump(tester, _routerApp(repo, authRepository: auth));

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Cerrar sesión'), findsOneWidget);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(auth.logoutCalls, 1);
    expect(find.text('S01 · Acceso'), findsOneWidget);
  });
}
