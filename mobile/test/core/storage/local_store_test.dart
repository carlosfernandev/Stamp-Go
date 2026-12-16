import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stampgo/core/storage/local_database.dart';
import 'package:stampgo/core/storage/local_store.dart';

Map<String, Object?> _event(String id, {String title = 'Festival Indie'}) => {
      'id': id,
      'creator_id': 'usr-1',
      'title': title,
      'description': 'Concierto',
      'location': 'Quito',
      'modality': 'FREE',
      'base_price_cents': 0,
      'fee_amount_cents': 0,
      'total_amount_cents': 0,
      'capacity': 10,
      'issued_count': 0,
      'starts_at': '2026-12-20T20:00:00Z',
      'original_cutoff_at': '2026-12-19T20:00:00Z',
      'cutoff_at': '2026-12-19T20:00:00Z',
      'status': 'OPEN',
      'synced_at': '2026-12-15T00:00:00Z',
    };

Map<String, Object?> _rosterEntry(
  String ticketId,
  String eventId,
  String qrToken, {
  String status = 'ISSUED',
}) =>
    {
      'ticket_id': ticketId,
      'event_id': eventId,
      'qr_token': qrToken,
      'short_code': 'STG-AAAAAA',
      'attendee_name': 'Ana Uno',
      'attendee_email': 'ana@example.org',
      'status': status,
      'checked_in_at': null,
      'sync_state': 'SYNCED',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalDatabase database;
  late LocalStore store;

  setUp(() async {
    sqfliteFfiInit();
    database = LocalDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    store = LocalStore(database);
    await database.open();
  });

  tearDown(() async {
    await database.close();
  });

  test('creates the SAD/03 §3.2 tables and the unique roster gate index',
      () async {
    final db = await database.open();
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    expect(
      tables.map((row) => row['name']),
      containsAll([
        'cached_events',
        'my_tickets',
        'closed_roster_entries',
        'checkin_sync_queue',
        'sync_metadata',
      ]),
    );
    final indexes = await db.rawQuery(
      "SELECT name, sql FROM sqlite_master WHERE type = 'index'",
    );
    final gate = indexes.firstWhere((row) => row['name'] == 'idx_roster_event_qr');
    expect(gate['sql'], contains('UNIQUE'));
    expect(gate['sql'], contains('event_id, qr_token'));
  });

  test('replacing cached events advances lastSyncedAt only on success',
      () async {
    await store.replaceCachedEvents(
      events: [_event('evt-1')],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );
    expect(await store.lastSyncedAt(LocalStore.eventsResource),
        '2026-12-15T10:00:00Z');

    await store.replaceCachedEvents(
      events: [_event('evt-2'), _event('evt-3')],
      syncedAtUtc: '2026-12-15T11:00:00Z',
    );
    final cached = await store.getCachedEvents();
    expect(cached.map((row) => row['id']), ['evt-2', 'evt-3']);
    expect(await store.lastSyncedAt(LocalStore.eventsResource),
        '2026-12-15T11:00:00Z');
  });

  test('interrupted roster download keeps the previous complete snapshot',
      () async {
    await store.replaceRoster(
      eventId: 'evt-1',
      entries: [_rosterEntry('tkt-1', 'evt-1', 'TOKEN-A')],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );

    // Download cut at 90%: the duplicate qr_token violates the unique gate
    // index mid-transaction, so nothing of the new snapshot may land.
    await expectLater(
      store.replaceRoster(
        eventId: 'evt-1',
        entries: [
          _rosterEntry('tkt-2', 'evt-1', 'TOKEN-B'),
          _rosterEntry('tkt-3', 'evt-1', 'TOKEN-B'),
        ],
        syncedAtUtc: '2026-12-15T11:00:00Z',
      ),
      throwsA(isA<DatabaseException>()),
    );

    final surviving = await store.findRosterEntry('evt-1', 'TOKEN-A');
    expect(surviving, isNotNull);
    expect(surviving!['ticket_id'], 'tkt-1');
    expect(await store.findRosterEntry('evt-1', 'TOKEN-B'), isNull);
    expect(await store.lastSyncedAt(LocalStore.rosterResource('evt-1')),
        '2026-12-15T10:00:00Z');
  });

  test('roster lookup is by exact (event, qr_token) pair', () async {
    await store.replaceRoster(
      eventId: 'evt-1',
      entries: [_rosterEntry('tkt-1', 'evt-1', 'TOKEN-A')],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );
    expect(await store.findRosterEntry('evt-1', 'TOKEN-A'), isNotNull);
    expect(await store.findRosterEntry('evt-1', 'TOKEN-OTHER'), isNull);
    expect(await store.findRosterEntry('evt-2', 'TOKEN-A'), isNull);
  });

  test('mark used is atomic and rejects the duplicate scan (D01)', () async {
    await store.replaceRoster(
      eventId: 'evt-1',
      entries: [_rosterEntry('tkt-1', 'evt-1', 'TOKEN-A')],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );

    final first = await store.markRosterEntryUsed(
      eventId: 'evt-1',
      qrToken: 'TOKEN-A',
      operationId: 'op-1',
      checkedInAtUtc: '2026-12-20T21:14:03Z',
    );
    expect(first, isTrue);

    final entry = await store.findRosterEntry('evt-1', 'TOKEN-A');
    expect(entry!['status'], 'USED');
    expect(entry['checked_in_at'], '2026-12-20T21:14:03Z');
    expect(entry['sync_state'], 'PENDING_SYNC');
    expect(await store.pendingSyncCount(), 1);

    final second = await store.markRosterEntryUsed(
      eventId: 'evt-1',
      qrToken: 'TOKEN-A',
      operationId: 'op-2',
      checkedInAtUtc: '2026-12-20T21:15:00Z',
    );
    expect(second, isFalse);
    expect(await store.pendingSyncCount(), 1);
    expect((await store.pendingSyncQueue()).single['operation_id'], 'op-1');
  });

  test('roster refresh preserves pending offline check-ins', () async {
    await store.replaceRoster(
      eventId: 'evt-1',
      entries: [_rosterEntry('tkt-1', 'evt-1', 'TOKEN-A')],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );
    await store.markRosterEntryUsed(
      eventId: 'evt-1',
      qrToken: 'TOKEN-A',
      operationId: 'op-1',
      checkedInAtUtc: '2026-12-20T21:14:03Z',
    );

    await store.replaceRoster(
      eventId: 'evt-1',
      entries: [_rosterEntry('tkt-1', 'evt-1', 'TOKEN-A', status: 'ISSUED')],
      syncedAtUtc: '2026-12-15T12:00:00Z',
    );

    expect(await store.pendingSyncCount(), 1);
    expect((await store.pendingSyncQueue()).single['ticket_id'], 'tkt-1');
  });

  test('purge removes every private table in one transaction (D03)', () async {
    await store.replaceCachedEvents(
      events: [_event('evt-1')],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );
    await store.replaceRoster(
      eventId: 'evt-1',
      entries: [_rosterEntry('tkt-1', 'evt-1', 'TOKEN-A')],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );
    await store.markRosterEntryUsed(
      eventId: 'evt-1',
      qrToken: 'TOKEN-A',
      operationId: 'op-1',
      checkedInAtUtc: '2026-12-20T21:14:03Z',
    );

    await store.purgeAllUserData();

    expect(await store.getCachedEvents(), isEmpty);
    expect(await store.findRosterEntry('evt-1', 'TOKEN-A'), isNull);
    expect(await store.pendingSyncCount(), 0);
    expect(await store.lastSyncedAt(LocalStore.eventsResource), isNull);
    expect(await store.lastSyncedAt(LocalStore.rosterResource('evt-1')), isNull);
  });
}
