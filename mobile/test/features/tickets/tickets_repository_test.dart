import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/storage/local_database.dart';
import 'package:stampgo/core/storage/local_store.dart';
import 'package:stampgo/core/storage/secure_session_store.dart';
import 'package:stampgo/features/tickets/data/datasources/remote_tickets_datasource.dart';
import 'package:stampgo/features/tickets/data/repositories/tickets_repository_impl.dart';
import 'package:stampgo/features/tickets/domain/ticket.dart';
import 'package:stampgo/features/tickets/domain/ticket_failure.dart';

class _FakeRemote implements RemoteTicketsDataSource {
  PurchaseOutcome? next;
  TicketFailure? error;
  int calls = 0;

  @override
  Future<PurchaseOutcome> issueFree(String eventId, String accessToken) async {
    calls++;
    if (error != null) throw error!;
    return next!;
  }

  @override
  Future<PurchaseOutcome> purchase(
    String eventId, {
    required String cardNumber,
    required String cardHolder,
    required String expiry,
    required String cvv,
    required int expectedTotalCents,
    required String accessToken,
  }) async {
    calls++;
    if (error != null) throw error!;
    return next!;
  }

  List<StoredTicket> myTicketsResult = [];

  @override
  Future<List<StoredTicket>> fetchMyTickets(
    String accessToken, {
    required String userId,
  }) async {
    calls++;
    if (error != null) throw error!;
    return myTicketsResult;
  }
}

IssuedTicket _ticket() => IssuedTicket(
  ticketId: 'tkt-1',
  eventId: 'evt-1',
  shortCode: 'STG-ABC123',
  status: 'ISSUED',
  issuedAt: DateTime.utc(2026, 12, 15),
  qrToken: 'token-256bits',
);

TicketPayment _payment({String status = 'APPROVED', String? reason}) =>
    TicketPayment(
      paymentId: 'pay-1',
      status: status,
      basePriceCents: 2500,
      feeAmountCents: 200,
      totalAmountCents: 2700,
      cardBrand: 'VISA_TEST',
      cardLast4Test: '1111',
      rejectionReason: reason,
    );

void _mockSecureStorage(Map<String, String> backing) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (call) async {
          final args = call.arguments as Map<dynamic, dynamic>?;
          final key = args?['key'] as String?;
          switch (call.method) {
            case 'read':
              return backing[key];
            case 'write':
              backing[key!] = args!['value'] as String;
              return null;
            case 'delete':
              backing.remove(key);
              return null;
            case 'deleteAll':
              backing.clear();
              return null;
            default:
              return null;
          }
        },
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalDatabase database;
  late LocalStore localStore;
  late _FakeRemote remote;
  late bool hasNetwork;

  TicketsRepositoryImpl build() => TicketsRepositoryImpl(
    remote: remote,
    probe: ConnectivityProbe(
      hasNetworkInterface: () async => hasNetwork,
      healthProbe: () async => true,
    ),
    localStore: localStore,
    secureSessionStore: SecureSessionStore(),
  );

  const eventArgs = (
    eventId: 'evt-1',
    eventTitle: 'Festival Indie',
    eventLocation: 'Quito',
    eventStartsAtIso: '2026-12-20T20:00:00.000Z',
  );

  setUp(() async {
    _mockSecureStorage({});
    await SecureSessionStore().saveSession(
      const SecureSession(
        accessToken: 'jwt-token',
        userId: 'usr-1',
        email: 'ana@example.org',
        fullName: 'Ana Uno',
        expiresAtUtc: '2027-01-01T00:00:00Z',
      ),
    );
    sqfliteFfiInit();
    database = LocalDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    localStore = LocalStore(database);
    await database.open();
    remote = _FakeRemote();
    hasNetwork = true;
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'approved purchase persists the confirmed ticket locally (S05-ready)',
    () async {
      remote.next = PurchaseOutcome(payment: _payment(), ticket: _ticket());
      final outcome = await build().purchaseTicket(
        eventId: eventArgs.eventId,
        eventTitle: eventArgs.eventTitle,
        eventLocation: eventArgs.eventLocation,
        eventStartsAtIso: eventArgs.eventStartsAtIso,
        cardNumber: '4111111111111111',
        cardHolder: 'Ana Uno',
        expiry: '12/28',
        cvv: '123',
        expectedTotalCents: 2700,
      );
      expect(outcome.isApproved, isTrue);

      final mine = await localStore.getMyTickets();
      expect(mine.single['ticket_id'], 'tkt-1');
      expect(mine.single['sync_origin'], 'CONFIRMED_SERVER');
      expect(mine.single['total_paid_cents'], 2700);
      expect(mine.single['qr_payload_json'], contains('token-256bits'));
    },
  );

  test('free issuance persists with zero paid', () async {
    remote.next = PurchaseOutcome(payment: null, ticket: _ticket());
    final outcome = await build().issueFreeTicket(
      eventId: eventArgs.eventId,
      eventTitle: eventArgs.eventTitle,
      eventLocation: eventArgs.eventLocation,
      eventStartsAtIso: eventArgs.eventStartsAtIso,
    );
    expect(outcome.isApproved, isTrue);
    expect((await localStore.getMyTickets()).single['total_paid_cents'], 0);
  });

  test(
    'declined purchase persists nothing and consumes no local seat',
    () async {
      remote.next = PurchaseOutcome(
        payment: _payment(
          status: 'DECLINED',
          reason: 'INSUFFICIENT_FUNDS_SIMULATED',
        ),
        ticket: null,
      );
      final outcome = await build().purchaseTicket(
        eventId: eventArgs.eventId,
        eventTitle: eventArgs.eventTitle,
        eventLocation: eventArgs.eventLocation,
        eventStartsAtIso: eventArgs.eventStartsAtIso,
        cardNumber: '4000000000000002',
        cardHolder: 'Ana Uno',
        expiry: '12/28',
        cvv: '123',
        expectedTotalCents: 2700,
      );
      expect(outcome.isApproved, isFalse);
      expect(outcome.declinedMessage, contains('fondos insuficientes'));
      expect(await localStore.getMyTickets(), isEmpty);
    },
  );

  test(
    'airplane mode blocks issuance: no server call, no local ticket (P06)',
    () async {
      hasNetwork = false;
      remote.next = PurchaseOutcome(payment: _payment(), ticket: _ticket());
      await expectLater(
        build().purchaseTicket(
          eventId: eventArgs.eventId,
          eventTitle: eventArgs.eventTitle,
          eventLocation: eventArgs.eventLocation,
          eventStartsAtIso: eventArgs.eventStartsAtIso,
          cardNumber: '4111111111111111',
          cardHolder: 'Ana Uno',
          expiry: '12/28',
          cvv: '123',
          expectedTotalCents: 2700,
        ),
        throwsA(
          isA<TicketFailure>().having(
            (f) => f.kind,
            'kind',
            TicketFailureKind.offlineNoNetwork,
          ),
        ),
      );
      expect(remote.calls, 0);
      expect(await localStore.getMyTickets(), isEmpty);
    },
  );

  test(
    'card outside the test catalog never reaches the server (RN-17)',
    () async {
      await expectLater(
        build().purchaseTicket(
          eventId: eventArgs.eventId,
          eventTitle: eventArgs.eventTitle,
          eventLocation: eventArgs.eventLocation,
          eventStartsAtIso: eventArgs.eventStartsAtIso,
          cardNumber: '4242424242424242',
          cardHolder: 'Ana Uno',
          expiry: '12/28',
          cvv: '123',
          expectedTotalCents: 2700,
        ),
        throwsA(
          isA<TicketFailure>().having(
            (f) => f.fieldErrors['testCardNumber'],
            'testCardNumber',
            contains('perfiles de tarjeta de prueba'),
          ),
        ),
      );
      expect(remote.calls, 0);
      expect(await localStore.getMyTickets(), isEmpty);
    },
  );
}
