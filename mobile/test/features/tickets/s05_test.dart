import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stampgo/core/config/app_config.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/storage/local_database.dart';
import 'package:stampgo/core/storage/local_store.dart';
import 'package:stampgo/core/storage/secure_session_store.dart';
import 'package:stampgo/core/theme/stampgo_theme.dart';
import 'package:stampgo/core/theme/stampgo_tokens.dart';
import 'package:stampgo/features/tickets/data/repositories/tickets_repository_impl.dart';
import 'package:stampgo/features/tickets/domain/ticket.dart';
import 'package:stampgo/features/tickets/domain/ticket_failure.dart';
import 'package:stampgo/features/tickets/domain/tickets_repository.dart';
import 'package:stampgo/features/tickets/presentation/s05_my_tickets_screen.dart';
import 'package:stampgo/features/tickets/presentation/widgets/qr_ticket_viewer.dart';
import 'package:stampgo/features/tickets/data/datasources/remote_tickets_datasource.dart';

StoredTicket _stored(
  String ticketId,
  String userId, {
  String status = 'ISSUED',
  DateTime? checkedInAt,
}) => StoredTicket(
  ticketId: ticketId,
  userId: userId,
  eventId: 'evt-1',
  eventTitle: 'Festival Indie',
  eventLocation: 'Quito',
  eventStartsAt: DateTime.utc(2026, 12, 20, 20),
  qrToken: 'TOKEN-$ticketId',
  qrPayloadJson:
      '{"v":1,"eventId":"evt-1","ticketId":"$ticketId","qrToken":"TOKEN-$ticketId"}',
  shortCode: 'STG-ABC123',
  status: status,
  totalPaidCents: 2700,
  issuedAt: DateTime.utc(2026, 12, 15),
  checkedInAt: checkedInAt,
  syncOrigin: 'CONFIRMED_SERVER',
);

class _FakeTicketsRepository implements TicketsRepository {
  List<StoredTicket> stored = [];
  StampGoConnectivity connectivity = StampGoConnectivity.offlineNoNetwork;

  @override
  Future<List<StoredTicket>> myTickets() async => stored;

  @override
  Future<List<StoredTicket>> refreshMyTickets() async {
    throw TicketFailure(
      TicketFailureKind.offlineNoNetwork,
      connectivity: StampGoConnectivity.offlineNoNetwork,
    );
  }

  @override
  Future<DateTime?> lastSyncedAt() async => DateTime(2026, 12, 15, 10, 30);

  @override
  Future<PurchaseOutcome> issueFreeTicket({
    required String eventId,
    required String eventTitle,
    required String eventLocation,
    required String eventStartsAtIso,
  }) async => throw UnimplementedError();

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
  }) async => throw UnimplementedError();
}

class _FakeRemote implements RemoteTicketsDataSource {
  List<StoredTicket> result = [];

  @override
  Future<List<StoredTicket>> fetchMyTickets(
    String accessToken, {
    required String userId,
  }) async => result;

  @override
  Future<PurchaseOutcome> issueFree(String eventId, String accessToken) async =>
      throw UnimplementedError();

  @override
  Future<PurchaseOutcome> purchase(
    String eventId, {
    required String cardNumber,
    required String cardHolder,
    required String expiry,
    required String cvv,
    required int expectedTotalCents,
    required String accessToken,
  }) async => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('myTickets from disk (repository)', () {
    late LocalDatabase database;
    late LocalStore localStore;
    late SecureSessionStore secure;
    late bool hasNetwork;
    late _FakeRemote remote;

    TicketsRepositoryImpl build() => TicketsRepositoryImpl(
      remote: remote,
      probe: ConnectivityProbe(
        hasNetworkInterface: () async => hasNetwork,
        healthProbe: () async => true,
      ),
      localStore: localStore,
      secureSessionStore: secure,
    );

    setUp(() async {
      final backing = <String, String>{};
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
      secure = SecureSessionStore();
      await secure.saveSession(
        const SecureSession(
          accessToken: 'jwt-token',
          userId: 'usr-me',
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
      hasNetwork = false;
    });

    tearDown(() async {
      await database.close();
    });

    test('returns only the signed-in user tickets, offline', () async {
      await localStore.saveMyTickets(
        tickets: [
          _stored('tkt-mine', 'usr-me').toRow(),
          _stored('tkt-other', 'usr-other').toRow(),
        ],
        syncedAtUtc: '2026-12-15T10:00:00Z',
      );
      final mine = await build().myTickets();
      expect(mine.map((t) => t.ticketId), ['tkt-mine']);
      expect(mine.single.qrPayloadString, contains('"v":1'));
    });

    test('refresh replaces the snapshot atomically when online', () async {
      hasNetwork = true;
      remote.result = [_stored('tkt-fresh', 'usr-me')];
      await localStore.saveMyTickets(
        tickets: [_stored('tkt-stale', 'usr-me').toRow()],
        syncedAtUtc: '2026-12-15T09:00:00Z',
      );
      final fresh = await build().refreshMyTickets();
      expect(fresh.single.ticketId, 'tkt-fresh');
      expect((await build().myTickets()).single.ticketId, 'tkt-fresh');
      expect(await build().lastSyncedAt(), isNotNull);
    });
  });

  group('S05 widget (offline, dark theme)', () {
    Future<void> pumpS05(
      WidgetTester tester,
      _FakeTicketsRepository repo, {
      ThemeData? theme,
    }) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final config = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');
      await tester.pumpWidget(
        MaterialApp.router(
          theme: theme ?? buildStampGoTheme(),
          routerConfig: GoRouter(
            initialLocation: '/tickets',
            routes: [
              GoRoute(
                path: '/tickets',
                builder: (context, state) =>
                    S05MyTicketsScreen(config: config, repository: repo),
              ),
              GoRoute(
                path: '/events',
                builder: (context, state) =>
                    const Scaffold(body: Text('S02 · Eventos')),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('shows local tickets and opens the QR viewer', (tester) async {
      final repo = _FakeTicketsRepository()
        ..stored = [_stored('tkt-1', 'usr-me')];
      await pumpS05(tester, repo);

      expect(find.text('Festival Indie'), findsOneWidget);
      expect(find.textContaining('STG-ABC123'), findsOneWidget);

      await tester.tap(find.text('Festival Indie'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(QrTicketViewer), findsOneWidget);
      expect(find.text('STG-ABC123'), findsWidgets);
      expect(find.byType(QrImageView), findsOneWidget);
      // The encoded payload itself is asserted at the domain level
      // (StoredTicket.qrPayloadString in the repository tests above).
    });

    testWidgets('QR canvas stays light under a dark system theme', (
      tester,
    ) async {
      final repo = _FakeTicketsRepository()
        ..stored = [
          _stored(
            'tkt-1',
            'usr-me',
            status: 'USED',
            checkedInAt: DateTime.utc(2026, 12, 20, 21, 14),
          ),
        ];
      final dark = ThemeData.dark().copyWith(
        extensions: const [StampGoSemanticColors.light],
      );
      await pumpS05(tester, repo, theme: dark);

      await tester.tap(find.text('Festival Indie'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final canvas = tester.widget<Container>(
        find.byKey(const Key('qrCanvas')),
      );
      expect(canvas.color, StampGoSemanticColors.light.surfaceQrSafe);
      expect(find.textContaining('USED'), findsWidgets);
      expect(find.textContaining('Ingresó:'), findsOneWidget);
    });

    testWidgets('empty state explains there are no confirmed tickets yet', (
      tester,
    ) async {
      final repo = _FakeTicketsRepository();
      await pumpS05(tester, repo);
      expect(
        find.textContaining('Aún no tienes tickets confirmados'),
        findsOneWidget,
      );
      expect(find.byType(QrImageView), findsNothing);
    });
  });
}
