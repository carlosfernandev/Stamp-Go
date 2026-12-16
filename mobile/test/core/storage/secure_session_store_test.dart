import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/core/storage/local_database.dart';
import 'package:stampgo/core/storage/local_store.dart';
import 'package:stampgo/core/storage/logout_data_purge.dart';
import 'package:stampgo/core/storage/secure_session_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// In-memory stand-in for the platform secure-storage channel: the real
/// plugin encrypts into Android Keystore; here we only verify which keys
/// the app writes/deletes, never domain data next to the session.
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
        case 'containsKey':
          return backing.containsKey(key);
        case 'deleteAll':
          backing.clear();
          return null;
        default:
          return null;
      }
    },
  );
}

const _session = SecureSession(
  accessToken: 'jwt-token',
  userId: 'usr-1',
  email: 'ana@example.org',
  fullName: 'Ana Uno',
  expiresAtUtc: '2026-12-18T00:00:00Z',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, String> backing;
  late SecureSessionStore secureStore;

  setUp(() {
    backing = {};
    _mockSecureStorage(backing);
    secureStore = SecureSessionStore();
  });

  test('session round-trips through secure storage with auth.* keys',
      () async {
    await secureStore.saveSession(_session);

    expect(
      backing.keys,
      containsAll([
        'auth.access_token',
        'auth.user_id',
        'auth.email',
        'auth.full_name',
        'auth.expires_at_utc',
      ]),
    );
    final read = await secureStore.readSession();
    expect(read, isNotNull);
    expect(read!.accessToken, 'jwt-token');
    expect(read.userId, 'usr-1');
    expect(read.expiresAtUtc, '2026-12-18T00:00:00Z');
  });

  test('readSession returns null when incomplete (cold start → S01)',
      () async {
    expect(await secureStore.readSession(), isNull);
    backing['auth.access_token'] = 'only-token';
    expect(await secureStore.readSession(), isNull);
  });

  test('expired session is detectable without touching the server',
      () async {
    expect(_session.isExpiredAt(DateTime.utc(2026, 12, 17)), isFalse);
    expect(_session.isExpiredAt(DateTime.utc(2026, 12, 19)), isTrue);
  });

  test('logout purge warns the exact pending count and isolates users (D03)',
      () async {
    sqfliteFfiInit();
    final database = LocalDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final localStore = LocalStore(database);
    final purge = LogoutDataPurge(
      localStore: localStore,
      secureSessionStore: secureStore,
    );

    await secureStore.saveSession(_session);
    await localStore.replaceRoster(
      eventId: 'evt-1',
      entries: [
        {
          'ticket_id': 'tkt-1',
          'event_id': 'evt-1',
          'qr_token': 'TOKEN-A',
          'short_code': 'STG-AAAAAA',
          'attendee_name': 'Ana Uno',
          'attendee_email': 'ana@example.org',
          'status': 'ISSUED',
          'checked_in_at': null,
          'sync_state': 'SYNCED',
        },
      ],
      syncedAtUtc: '2026-12-15T10:00:00Z',
    );
    await localStore.markRosterEntryUsed(
      eventId: 'evt-1',
      qrToken: 'TOKEN-A',
      operationId: 'op-1',
      checkedInAtUtc: '2026-12-20T21:14:03Z',
    );

    expect(await purge.pendingSyncCount(), 1);
    final warnedPending = await purge.purge();
    expect(warnedPending, 1);

    // Nothing of the first user survives: session, QRs, roster or counters.
    expect(backing, isEmpty);
    expect(await secureStore.readSession(), isNull);
    expect(await localStore.findRosterEntry('evt-1', 'TOKEN-A'), isNull);
    expect(await localStore.pendingSyncCount(), 0);

    await database.close();
  });
}
