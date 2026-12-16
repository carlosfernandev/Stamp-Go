import 'package:sqflite/sqflite.dart';

import 'local_database.dart';

/// Offline-first local store over SQLite (`local-store` datasource).
///
/// Row maps use the exact column names of SAD/03 §3.2. Every multi-row
/// write (catalog refresh, roster download, ticket save, check-in queue)
/// executes in one transaction: either the whole new snapshot lands or the
/// previous one survives untouched (RNF08) — never a mixed snapshot.
class LocalStore {
  LocalStore(this._database);

  final LocalDatabase _database;

  Future<Database> get _db => _database.open();

  static const String eventsResource = 'events';
  static const String myTicketsResource = 'my_tickets';

  static String rosterResource(String eventId) => 'roster:$eventId';

  Future<void> _setSyncedAt(
    Transaction txn,
    String resourceKey,
    String syncedAtUtc,
  ) async {
    await txn.insert('sync_metadata', {
      'resource_key': resourceKey,
      'last_synced_at': syncedAtUtc,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Atomically replaces the cached event catalog and advances its
  /// `lastSyncedAt` only after the whole snapshot is written.
  Future<void> replaceCachedEvents({
    required List<Map<String, Object?>> events,
    required String syncedAtUtc,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('cached_events');
      for (final event in events) {
        await txn.insert('cached_events', event);
      }
      await _setSyncedAt(txn, eventsResource, syncedAtUtc);
    });
  }

  Future<List<Map<String, Object?>>> getCachedEvents() async {
    final db = await _db;
    return db.query('cached_events', orderBy: 'starts_at ASC');
  }

  /// Atomically upserts the signed-in user's confirmed tickets.
  Future<void> saveMyTickets({
    required List<Map<String, Object?>> tickets,
    required String syncedAtUtc,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final ticket in tickets) {
        await txn.insert(
          'my_tickets',
          ticket,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _setSyncedAt(txn, myTicketsResource, syncedAtUtc);
    });
  }

  /// Atomically upserts one cached event (detail refresh) and advances
  /// the catalog `lastSyncedAt` only after the write lands.
  Future<void> upsertCachedEvent({
    required Map<String, Object?> event,
    required String syncedAtUtc,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'cached_events',
        event,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _setSyncedAt(txn, eventsResource, syncedAtUtc);
    });
  }

  /// Atomically replaces the whole local ticket snapshot (online
  /// refresh): a failure mid-write keeps the previous snapshot.
  Future<void> replaceMyTickets({
    required List<Map<String, Object?>> tickets,
    required String syncedAtUtc,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('my_tickets');
      for (final ticket in tickets) {
        await txn.insert('my_tickets', ticket);
      }
      await _setSyncedAt(txn, myTicketsResource, syncedAtUtc);
    });
  }

  Future<List<Map<String, Object?>>> getMyTickets() async {
    final db = await _db;
    return db.query('my_tickets', orderBy: 'issued_at DESC');
  }

  /// Atomically replaces one event's closed roster (gate download).
  ///
  /// The `PENDING_SYNC` queue is never touched here, so local check-ins
  /// captured offline survive a roster refresh (RF-008).
  Future<void> replaceRoster({
    required String eventId,
    required List<Map<String, Object?>> entries,
    required String syncedAtUtc,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'closed_roster_entries',
        where: 'event_id = ?',
        whereArgs: [eventId],
      );
      for (final entry in entries) {
        await txn.insert('closed_roster_entries', entry);
      }
      await _setSyncedAt(txn, rosterResource(eventId), syncedAtUtc);
    });
  }

  /// All locally stored roster entries of one event (offline-readable
  /// once downloaded; empty before the first download).
  Future<List<Map<String, Object?>>> rosterEntries(String eventId) async {
    final db = await _db;
    return db.query(
      'closed_roster_entries',
      where: 'event_id = ?',
      whereArgs: [eventId],
      orderBy: 'attendee_name ASC',
    );
  }

  /// Exact indexed lookup by (event, qr_token) — instant even with
  /// thousands of roster rows (S06 gate path).
  Future<Map<String, Object?>?> findRosterEntry(
    String eventId,
    String qrToken,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'closed_roster_entries',
      where: 'event_id = ? AND qr_token = ?',
      whereArgs: [eventId, qrToken],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Atomic gate invalidation: `ISSUED → USED` + `PENDING_SYNC` queue row
  /// in one transaction. Returns false (writing nothing) when the entry is
  /// missing or already used (D01 duplicate scan).
  Future<bool> markRosterEntryUsed({
    required String eventId,
    required String qrToken,
    required String operationId,
    required String checkedInAtUtc,
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'closed_roster_entries',
        columns: ['ticket_id', 'status'],
        where: 'event_id = ? AND qr_token = ?',
        whereArgs: [eventId, qrToken],
        limit: 1,
      );
      if (rows.isEmpty || rows.first['status'] != 'ISSUED') return false;
      await txn.update(
        'closed_roster_entries',
        {
          'status': 'USED',
          'checked_in_at': checkedInAtUtc,
          'sync_state': 'PENDING_SYNC',
        },
        where: 'event_id = ? AND qr_token = ?',
        whereArgs: [eventId, qrToken],
      );
      await txn.insert('checkin_sync_queue', {
        'operation_id': operationId,
        'event_id': eventId,
        'ticket_id': rows.first['ticket_id'],
        'qr_token': qrToken,
        'checked_in_at': checkedInAtUtc,
        'sync_status': 'PENDING_SYNC',
        'attempt_count': 0,
      });
      return true;
    });
  }

  /// Exact count of offline check-ins not yet confirmed by the server;
  /// shown to the user before a logout purge (RF-005).
  Future<int> pendingSyncCount() async {
    final db = await _db;
    final rows = await db.rawQuery(
      "SELECT COUNT(*) AS c FROM checkin_sync_queue "
      "WHERE sync_status = 'PENDING_SYNC'",
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<List<Map<String, Object?>>> pendingSyncQueue() async {
    final db = await _db;
    return db.query(
      'checkin_sync_queue',
      where: "sync_status = 'PENDING_SYNC'",
      orderBy: 'checked_in_at ASC',
    );
  }

  /// Advances a resource `lastSyncedAt` after a real successful sync.
  Future<void> touchSyncedAt(String resourceKey, String syncedAtUtc) async {
    final db = await _db;
    await db.transaction((txn) => _setSyncedAt(txn, resourceKey, syncedAtUtc));
  }

  /// Marks queue rows (and their roster entries) as `SYNCED` after the
  /// server confirms them (applied or already processed), in one txn.
  Future<void> markSyncConfirmed(List<String> operationIds) async {
    if (operationIds.isEmpty) return;
    final db = await _db;
    await db.transaction((txn) async {
      for (final operationId in operationIds) {
        final rows = await txn.query(
          'checkin_sync_queue',
          columns: ['ticket_id'],
          where: 'operation_id = ?',
          whereArgs: [operationId],
          limit: 1,
        );
        await txn.update(
          'checkin_sync_queue',
          {'sync_status': 'SYNCED', 'last_error': null},
          where: 'operation_id = ?',
          whereArgs: [operationId],
        );
        if (rows.isNotEmpty) {
          await txn.update(
            'closed_roster_entries',
            {'sync_state': 'SYNCED'},
            where: 'ticket_id = ?',
            whereArgs: [rows.first['ticket_id']],
          );
        }
      }
    });
  }

  /// Records a failed sync attempt per rejected operation without
  /// removing it from the queue (attempts + last server reason).
  Future<void> recordSyncRejections(
    Map<String, String> reasonByOperationId,
  ) async {
    if (reasonByOperationId.isEmpty) return;
    final db = await _db;
    await db.transaction((txn) async {
      for (final entry in reasonByOperationId.entries) {
        await txn.rawUpdate(
          'UPDATE checkin_sync_queue SET attempt_count = attempt_count + 1, '
          'last_error = ? WHERE operation_id = ?',
          [entry.value, entry.key],
        );
      }
    });
  }

  /// `lastSyncedAt` of the last *successful* sync for [resourceKey];
  /// null until the first successful one. Failed writes never advance it.
  Future<String?> lastSyncedAt(String resourceKey) async {
    final db = await _db;
    final rows = await db.query(
      'sync_metadata',
      columns: ['last_synced_at'],
      where: 'resource_key = ?',
      whereArgs: [resourceKey],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['last_synced_at'] as String?;
  }

  /// Logout purge (D03): every private table in one transaction, so no
  /// QR, roster, queue or counter of the previous user survives.
  Future<void> purgeAllUserData() async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('my_tickets');
      await txn.delete('closed_roster_entries');
      await txn.delete('checkin_sync_queue');
      await txn.delete('sync_metadata');
      await txn.delete('cached_events');
    });
  }
}
