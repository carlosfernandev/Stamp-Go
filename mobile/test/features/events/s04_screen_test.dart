import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stampgo/core/config/app_config.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/theme/stampgo_theme.dart';
import 'package:stampgo/features/events/domain/event.dart';
import 'package:stampgo/features/events/domain/events_repository.dart';
import 'package:stampgo/features/events/presentation/s04_event_detail_screen.dart';
import 'package:stampgo/features/tickets/domain/ticket.dart';
import 'package:stampgo/features/tickets/domain/ticket_failure.dart';
import 'package:stampgo/features/tickets/domain/tickets_repository.dart';

class _FakeEventsRepository implements EventsRepository {
  StampGoEvent event = _paidEvent();
  StampGoConnectivity connectivity = StampGoConnectivity.online;

  static StampGoEvent _paidEvent() => StampGoEvent(
    id: 'evt-1',
    creatorId: 'otro',
    title: 'Festival Indie',
    description: '',
    location: 'Quito',
    modality: 'PAID',
    basePriceCents: 2500,
    feeAmountCents: 200,
    totalAmountCents: 2700,
    capacity: 10,
    issuedCount: 1,
    remainingCapacity: 9,
    startsAt: DateTime.utc(2026, 12, 20, 20),
    originalCutoffAt: DateTime.utc(2027, 6, 19, 20),
    cutoffAt: DateTime.utc(2027, 6, 19, 20),
    status: 'OPEN',
  );

  @override
  Future<EventsReadResult> getEvent(String eventId) async => EventsReadResult(
    events: [event],
    connectivity: connectivity,
    fromCache: connectivity != StampGoConnectivity.online,
    lastSyncedAt: DateTime(2026, 12, 15, 10, 30),
  );

  @override
  Future<EventsReadResult> listEvents() async => EventsReadResult(
    events: [event],
    connectivity: connectivity,
    fromCache: false,
    lastSyncedAt: null,
  );

  @override
  Future<StampGoEvent> createEvent(EventDraft draft) async =>
      draft.toEventStub('evt-x', 'me');

  @override
  Future<StampGoEvent> updateCutoff(
    String eventId,
    DateTime newCutoffAt,
  ) async => event;

  @override
  Future<RosterDownload> downloadRoster(String eventId) async => RosterDownload(
    eventId: eventId,
    entries: [],
    downloadedAt: DateTime.utc(2026),
  );

  @override
  Future<List<RosterEntry>> cachedRoster(String eventId) async => [];

  @override
  Future<String?> currentUserId() async => 'me';

  @override
  Future<DateTime?> lastSyncedAt({String? rosterEventId}) async => null;
}

class _FakeTicketsRepository implements TicketsRepository {
  PurchaseOutcome? next;
  TicketFailure? error;
  int calls = 0;

  @override
  Future<PurchaseOutcome> issueFreeTicket({
    required String eventId,
    required String eventTitle,
    required String eventLocation,
    required String eventStartsAtIso,
  }) async {
    calls++;
    if (error != null) throw error!;
    return next!;
  }

  @override
  Future<PurchaseOutcome> purchaseTicket({
    required String eventId,
    required String eventTitle,
    required String eventLocation,
    required String eventStartsAtIso,
    required String cardNumber,
    required String cardHolder,
    required String expiry,
    required String cvv,
    required int expectedTotalCents,
  }) async {
    calls++;
    if (error != null) throw error!;
    return next!;
  }

  @override
  Future<List<StoredTicket>> myTickets() async => [];

  @override
  Future<List<StoredTicket>> refreshMyTickets() async => [];

  @override
  Future<DateTime?> lastSyncedAt() async => null;
}

PurchaseOutcome _approved() => PurchaseOutcome(
  payment: const TicketPayment(
    paymentId: 'pay-1',
    status: 'APPROVED',
    basePriceCents: 2500,
    feeAmountCents: 200,
    totalAmountCents: 2700,
    cardBrand: 'VISA_TEST',
    cardLast4Test: '1111',
  ),
  ticket: IssuedTicket(
    ticketId: 'tkt-1',
    eventId: 'evt-1',
    shortCode: 'STG-ABC123',
    status: 'ISSUED',
    issuedAt: DateTime.utc(2026, 12, 15),
    qrToken: 'token-256bits',
  ),
);

Widget _app(_FakeEventsRepository events, _FakeTicketsRepository tickets) {
  final config = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');
  return MaterialApp.router(
    theme: buildStampGoTheme(),
    routerConfig: GoRouter(
      initialLocation: '/events/evt-1',
      routes: [
        GoRoute(
          path: '/events/:eventId',
          builder: (context, state) => S04EventDetailScreen(
            config: config,
            eventId: 'evt-1',
            eventsRepository: events,
            ticketsRepository: tickets,
          ),
        ),
        GoRoute(
          path: '/tickets',
          builder: (context, state) =>
              const Scaffold(body: Text('S05 · Mis Tickets')),
        ),
        GoRoute(
          path: '/events',
          builder: (context, state) =>
              const Scaffold(body: Text('S02 · Eventos')),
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
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _fillApprovedCard(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('testCardNumberField')),
    '4111111111111111',
  );
  await tester.enterText(
    find.byKey(const Key('testCardHolderField')),
    'Ana Uno',
  );
  await tester.enterText(find.byKey(const Key('testExpiryField')), '12/28');
  await tester.enterText(find.byKey(const Key('testCvvField')), '123');
}

Future<void> _tapPay(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Simular pago y emitir QR'));
  await tester.tap(find.text('Simular pago y emitir QR'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('detail shows tabular breakdown and the simulated warning', (
    tester,
  ) async {
    final events = _FakeEventsRepository();
    final tickets = _FakeTicketsRepository();
    await _pump(tester, _app(events, tickets));

    expect(find.text('Festival Indie'), findsOneWidget);
    expect(find.text('\$25.00'), findsOneWidget);
    expect(find.text('\$2.00'), findsOneWidget);
    expect(find.text('\$27.00'), findsOneWidget);
    expect(find.textContaining('Entorno de pago simulado'), findsOneWidget);
    expect(find.textContaining('No ingresar tarjetas reales'), findsOneWidget);
  });

  testWidgets('approved purchase confirms and navigates to S05', (
    tester,
  ) async {
    final events = _FakeEventsRepository();
    final tickets = _FakeTicketsRepository()..next = _approved();
    await _pump(tester, _app(events, tickets));
    await _fillApprovedCard(tester);
    await _tapPay(tester);

    expect(tickets.calls, 1);
    expect(find.textContaining('¡Ticket emitido!'), findsOneWidget);

    await tester.ensureVisible(find.text('Ver mi ticket en S05'));
    await tester.tap(find.text('Ver mi ticket en S05'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('S05 · Mis Tickets'), findsOneWidget);
  });

  testWidgets('declined test card shows the reason and allows retry', (
    tester,
  ) async {
    final events = _FakeEventsRepository();
    final tickets = _FakeTicketsRepository()
      ..next = const PurchaseOutcome(
        payment: TicketPayment(
          paymentId: 'pay-2',
          status: 'DECLINED',
          basePriceCents: 2500,
          feeAmountCents: 200,
          totalAmountCents: 2700,
          cardBrand: 'VISA_TEST',
          cardLast4Test: '0002',
          rejectionReason: 'INSUFFICIENT_FUNDS_SIMULATED',
        ),
        ticket: null,
      );
    await _pump(tester, _app(events, tickets));
    await _fillApprovedCard(tester);
    await _tapPay(tester);

    expect(
      find.textContaining('fondos insuficientes simulados'),
      findsOneWidget,
    );
    expect(find.textContaining('¡Ticket emitido!'), findsNothing);

    tickets.next = _approved();
    await _tapPay(tester);
    expect(find.textContaining('¡Ticket emitido!'), findsOneWidget);
  });

  testWidgets('airplane mode blocks payment with the real cause, no QR', (
    tester,
  ) async {
    final events = _FakeEventsRepository()
      ..connectivity = StampGoConnectivity.offlineNoNetwork;
    final tickets = _FakeTicketsRepository()
      ..error = const TicketFailure(
        TicketFailureKind.offlineNoNetwork,
        connectivity: StampGoConnectivity.offlineNoNetwork,
      );
    await _pump(tester, _app(events, tickets));
    await _fillApprovedCard(tester);
    await _tapPay(tester);

    expect(find.textContaining('Sin conexión a Internet'), findsOneWidget);
    expect(find.textContaining('No se creó ningún ticket'), findsOneWidget);
    expect(find.text('Ver mi ticket en S05'), findsNothing);
  });

  testWidgets('closed event disables issuance and explains why', (
    tester,
  ) async {
    final events = _FakeEventsRepository();
    final closed = StampGoEvent(
      id: 'evt-1',
      creatorId: 'otro',
      title: 'Festival Cerrado',
      description: '',
      location: 'Quito',
      modality: 'FREE',
      basePriceCents: 0,
      feeAmountCents: 0,
      totalAmountCents: 0,
      capacity: 10,
      issuedCount: 3,
      remainingCapacity: 7,
      startsAt: DateTime.utc(2026, 12, 20, 20),
      originalCutoffAt: DateTime.utc(2020, 1, 1, 20),
      cutoffAt: DateTime.utc(2020, 1, 1, 20),
      status: 'CUTOFF_CLOSED',
    );
    events.event = closed;
    final tickets = _FakeTicketsRepository();
    await _pump(tester, _app(events, tickets));

    expect(find.textContaining('ya cerró'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Obtener ticket gratuito'),
    );
    expect(button.onPressed, isNull);
    expect(tickets.calls, 0);
  });

  testWidgets('detail reads from cache offline with banner seal', (
    tester,
  ) async {
    final events = _FakeEventsRepository()
      ..connectivity = StampGoConnectivity.offlineNoNetwork;
    final tickets = _FakeTicketsRepository();
    await _pump(tester, _app(events, tickets));

    expect(find.text('Festival Indie'), findsOneWidget);
    expect(find.text('Sin conexión — Modo local'), findsOneWidget);
    expect(find.textContaining('2026-12-15 10:30'), findsOneWidget);
    expect(find.text('\$27.00'), findsOneWidget);
  });
}
