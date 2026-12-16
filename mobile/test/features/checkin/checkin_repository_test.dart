import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/storage/local_database.dart';
import 'package:stampgo/core/storage/local_store.dart';
import 'package:stampgo/core/storage/secure_session_store.dart';
import 'package:stampgo/features/checkin/data/datasources/remote_checkin_datasource.dart';
import 'package:stampgo/features/checkin/data/repositories/checkin_repository_impl.dart';
import 'package:stampgo/features/checkin/domain/checkin_repository.dart';
import 'package:stampgo/features/tickets/domain/ticket.dart';

class _FakeRemote implements RemoteCheckinDataSource {
  RemoteSyncResult result = const RemoteSyncResult(
    appliedOperationIds: [],
    alreadyProcessedOperationIds: [],
    rejectedReasons: {},
  );
  Object? error;
  int calls = 0;
  List<CheckinSyncRecord> lastRecords = [];

  @override
  Future<RemoteSyncResult> sync(
    String eventId,
    String accessToken,
    List<CheckinSyncRecord> records,
  ) async {
    calls++;
    lastRecords = records;
    if (error != null) throw error!;
    return result;
  }
}

String _token(String seed) => (seed * 43).substring(0, 43);

String _payloadFor(String ticketId, String token, {String eventId = 'evt-1'}) =>
    jsonEncode({
      'v': 1,
      'eventId': eventId,
      'ticketId': ticketId,
      'qrToken': token,
    });

Map<String, Object?> _rosterRow(String ticketId, String token) => {
  'ticket_id': ticketId,
  'event_id': 'evt-1',
  'qr_token': token,
  'short_code': 'STG-AAAAAA',
  'attendee_name': 'Ana Uno',
  'attendee_email': 'ana@example.org',
  'status': 'ISSUED',
  'checked_in_at': null,
  'sync_state': 'SYNCED',
};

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
  late bool healthy;
  var opCounter = 0;

  CheckinRepositoryImpl build() => CheckinRepositoryImpl(
    remote: remote,
    probe: ConnectivityProbe(
      hasNetworkInterface: () async => hasNetwork,
      healthProbe: () async => healthy,
    ),
    localStore: localStore,
    secureSessionStore: SecureSessionStore(),
    operationIdGenerator: () =>
        '00000000-0000-4000-8000-${(++opCounter).toString().padLeft(12, '0')}',
    clock: () => DateTime.utc(2026, 12, 20, 21, 14, 3),
  );

  final tokenA = _token('A');
  final tokenB = _token('B');

  setUp(() async {
    _mockSecureStorage({});
    await SecureSessionStore().saveSession(
      const SecureSession(
        accessToken: 'jwt-token',
        userId: 'usr-creator',
        email: 'org@example.org',
        fullName: 'Org Uno',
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
    hasNetwork = false; // gate operation starts offline (P03/P05)
    healthy = true;
    opCounter = 0;
    await localStore.replaceRoster(
      eventId: 'evt-1',
      entries: [_rosterRow('tkt-a', tokenA), _rosterRow('tkt-b', tokenB)],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'first scan offline marks USED + queues PENDING_SYNC atomically',
    () async {
      final verdict = await build().scan(
        eventId: 'evt-1',
        rawCode: _payloadFor('tkt-a', tokenA),
      );
      expect(verdict.kind, ScanVerdictKind.valid);
      expect(verdict.attendeeName, 'Ana Uno');
      expect(verdict.checkedInAt, DateTime.utc(2026, 12, 20, 21, 14, 3));

      final entry = await localStore.findRosterEntry('evt-1', tokenA);
      expect(entry!['status'], 'USED');
      expect(await localStore.pendingSyncCount(), 1);
      expect(
        await build().rosterStats('evt-1'),
        isA<RosterStats>().having((s) => s.pendingSync, 'pending', 1),
      );
    },
  );

  test(
    'second scan (even after “restart”) is duplicate with first time (D01)',
    () async {
      final first = await build().scan(
        eventId: 'evt-1',
        rawCode: _payloadFor('tkt-a', tokenA),
      );
      expect(first.kind, ScanVerdictKind.valid);

      // New repository instance over the same disk = app restart.
      final second = await build().scan(
        eventId: 'evt-1',
        rawCode: _payloadFor('tkt-a', tokenA),
      );
      expect(second.kind, ScanVerdictKind.duplicate);
      expect(second.checkedInAt, DateTime.utc(2026, 12, 20, 21, 14, 3));
      expect(await localStore.pendingSyncCount(), 1);
    },
  );

  test('malformed and foreign QRs are invalid without touching disk', () async {
    final repository = build();
    final cases = <String, String>{
      'garbage': 'esto no es un QR',
      'otro-evento': _payloadFor('tkt-a', tokenA, eventId: 'evt-other'),
      'token-ajeno': _payloadFor('tkt-a', _token('Z')),
      'ticket-cruzado': _payloadFor('tkt-b', tokenA),
    };
    for (final entry in cases.entries) {
      final verdict = await repository.scan(
        eventId: 'evt-1',
        rawCode: entry.value,
      );
      expect(verdict.kind, ScanVerdictKind.invalid, reason: entry.key);
      expect(verdict.reason, isNotNull, reason: entry.key);
    }
    final stats = await repository.rosterStats('evt-1');
    expect(stats.used, 0);
    expect(stats.pendingSync, 0);
    expect(remote.calls, 0);
  });

  test('QR exhibited by S05 (StoredTicket payload) is accepted in S06',
      () async {
    final stored = StoredTicket(
      ticketId: 'tkt-a',
      userId: 'usr-attendee',
      eventId: 'evt-1',
      eventTitle: 'Festival Indie',
      eventLocation: 'Quito',
      eventStartsAt: DateTime.utc(2026, 12, 20, 20),
      qrToken: tokenA,
      qrPayloadJson: '',
      shortCode: 'STG-AAAAAA',
      status: 'ISSUED',
      totalPaidCents: 0,
      issuedAt: DateTime.utc(2026, 12, 15),
      checkedInAt: null,
      syncOrigin: 'CONFIRMED_SERVER',
    );
    final verdict = await build().scan(
      eventId: 'evt-1',
      rawCode: stored.qrPayloadString,
    );
    expect(verdict.kind, ScanVerdictKind.valid);
  });

  test('sync offline keeps the queue intact (P07 precondition)', () async {
    final repository = build();
    await repository.scan(
      eventId: 'evt-1',
      rawCode: _payloadFor('tkt-a', tokenA),
    );

    final outcome = await repository.syncPending('evt-1');
    expect(outcome.connectivity, StampGoConnectivity.offlineNoNetwork);
    expect(outcome.applied, 0);
    expect(remote.calls, 0);
    expect((await repository.rosterStats('evt-1')).pendingSync, 1);
  });

  test('reconnect sync drains the queue to SYNCED (P07/P10)', () async {
    final repository = build();
    await repository.scan(
      eventId: 'evt-1',
      rawCode: _payloadFor('tkt-a', tokenA),
    );
    final queue = await localStore.pendingSyncQueue();
    final operationId = queue.single['operation_id'] as String;

    hasNetwork = true;
    healthy = false; // P09 first: server still down, queue survives
    final downOutcome = await repository.syncPending('evt-1');
    expect(downOutcome.connectivity, StampGoConnectivity.remoteUnavailable);
    expect(remote.calls, 0);

    healthy = true; // P10: server back
    remote.result = RemoteSyncResult(
      appliedOperationIds: [operationId],
      alreadyProcessedOperationIds: [],
      rejectedReasons: {},
    );
    final outcome = await repository.syncPending('evt-1');
    expect(outcome.applied, 1);
    expect(remote.lastRecords.single.operationId, operationId);
    expect(
      remote.lastRecords.single.checkedInAt,
      DateTime.utc(2026, 12, 20, 21, 14, 3),
    );

    expect((await repository.rosterStats('evt-1')).pendingSync, 0);
    final entry = await localStore.findRosterEntry('evt-1', tokenA);
    expect(entry!['sync_state'], 'SYNCED');

    // Replay safety: syncing again is a no-op (alreadyProcessed path is
    // covered by an empty queue here; server-side dedupe is STG-07).
    final again = await repository.syncPending('evt-1');
    expect(again.applied, 0);
  });

  test(
    'server rejections keep the record pending with attempt recorded',
    () async {
      final repository = build();
      await repository.scan(
        eventId: 'evt-1',
        rawCode: _payloadFor('tkt-a', tokenA),
      );
      final queue = await localStore.pendingSyncQueue();
      final operationId = queue.single['operation_id'] as String;

      hasNetwork = true;
      remote.result = RemoteSyncResult(
        appliedOperationIds: [],
        alreadyProcessedOperationIds: [],
        rejectedReasons: {operationId: 'QR_TOKEN_MISMATCH'},
      );
      final outcome = await repository.syncPending('evt-1');
      expect(outcome.rejected, 1);
      expect((await repository.rosterStats('evt-1')).pendingSync, 1);
      final after = await localStore.pendingSyncQueue();
      expect(after.single['attempt_count'], 1);
      expect(after.single['last_error'], 'QR_TOKEN_MISMATCH');
    },
  );
}
