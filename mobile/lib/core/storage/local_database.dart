import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Local SQLite database (`stampgo_local.db`), schema v1 per SAD/03 §3.2.
///
/// ACID on disk (RNF08): every sync/download write runs inside a single
/// `db.transaction(...)`, so a crash or parse error mid-write preserves the
/// previous complete snapshot together with its real `lastSyncedAt`.
class LocalDatabase {
  LocalDatabase({this.factory, this.path});

  static const String databaseName = 'stampgo_local.db';
  static const int schemaVersion = 1;

  /// Injectable for tests (FFI factory + in-memory path); production
  /// defaults to the platform sqflite factory and databases directory.
  final DatabaseFactory? factory;
  final String? path;
  Database? _db;

  /// Opens (creating on first run) the on-disk database.
  ///
  /// Tests inject an FFI factory and an in-memory path; production uses the
  /// platform sqflite factory and the app databases directory.
  Future<Database> open() async {
    final existing = _db;
    if (existing != null && existing.isOpen) return existing;
    final factory =
        this.factory ?? (kIsWeb ? databaseFactoryFfiWeb : databaseFactory);
    final path =
        this.path ??
        (kIsWeb ? databaseName : '${await getDatabasesPath()}/$databaseName');
    _db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: _createSchema,
      ),
    );
    return _db!;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cached_events (
        id TEXT PRIMARY KEY,
        creator_id TEXT,
        title TEXT,
        description TEXT,
        location TEXT,
        modality TEXT,
        base_price_cents INTEGER,
        fee_amount_cents INTEGER,
        total_amount_cents INTEGER,
        capacity INTEGER,
        issued_count INTEGER,
        starts_at TEXT,
        original_cutoff_at TEXT,
        cutoff_at TEXT,
        status TEXT,
        synced_at TEXT
      )''');
    await db.execute('''
      CREATE TABLE my_tickets (
        ticket_id TEXT PRIMARY KEY,
        user_id TEXT,
        event_id TEXT,
        event_title TEXT,
        event_location TEXT,
        event_starts_at TEXT,
        qr_token TEXT,
        qr_payload_json TEXT,
        short_code TEXT,
        status TEXT,
        total_paid_cents INTEGER,
        issued_at TEXT,
        checked_in_at TEXT,
        sync_origin TEXT
      )''');
    await db.execute('''
      CREATE TABLE closed_roster_entries (
        ticket_id TEXT PRIMARY KEY,
        event_id TEXT,
        qr_token TEXT,
        short_code TEXT,
        attendee_name TEXT,
        attendee_email TEXT,
        status TEXT,
        checked_in_at TEXT,
        sync_state TEXT
      )''');
    // Critical gate index (SAD/03 §3.2): at most one roster entry per
    // (event, qr_token); lookup by that exact pair is indexed and instant.
    await db.execute(
      'CREATE UNIQUE INDEX idx_roster_event_qr '
      'ON closed_roster_entries(event_id, qr_token)',
    );
    await db.execute('''
      CREATE TABLE checkin_sync_queue (
        operation_id TEXT PRIMARY KEY,
        event_id TEXT,
        ticket_id TEXT,
        qr_token TEXT,
        checked_in_at TEXT,
        sync_status TEXT,
        attempt_count INTEGER,
        last_error TEXT
      )''');
    await db.execute('''
      CREATE TABLE sync_metadata (
        resource_key TEXT PRIMARY KEY,
        last_synced_at TEXT
      )''');
  }
}
