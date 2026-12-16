import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/storage/local_database.dart';
import 'package:stampgo/core/storage/local_store.dart';
import 'package:stampgo/core/storage/logout_data_purge.dart';
import 'package:stampgo/core/storage/secure_session_store.dart';
import 'package:stampgo/features/auth/data/datasources/remote_auth_datasource.dart';
import 'package:stampgo/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:stampgo/features/auth/domain/auth_failure.dart';
import 'package:stampgo/features/auth/domain/auth_session.dart';

class _FakeRemote implements RemoteAuthDataSource {
  AuthSession? result;
  AuthFailure? error;
  int calls = 0;
  int logoutCalls = 0;
  String? lastEmail;
  String? lastFullName;

  @override
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    calls++;
    lastFullName = fullName;
    lastEmail = email;
    if (error != null) throw error!;
    return result!;
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    calls++;
    lastEmail = email;
    if (error != null) throw error!;
    return result!;
  }

  @override
  Future<void> logout(String accessToken) async {
    logoutCalls++;
  }
}

AuthSession _session({String? expiresAt}) => AuthSession(
  userId: 'usr-1',
  fullName: 'Ana Uno',
  email: 'ana@example.org',
  accessToken: 'jwt-token',
  expiresAtUtc: DateTime.parse(expiresAt ?? '2027-01-01T00:00:00Z'),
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, String> backing;
  late SecureSessionStore secureStore;
  late LocalDatabase database;
  late LocalStore localStore;
  late _FakeRemote remote;
  late bool hasNetwork;
  late bool healthy;

  AuthRepositoryImpl buildRepository() => AuthRepositoryImpl(
    remote: remote,
    probe: ConnectivityProbe(
      hasNetworkInterface: () async => hasNetwork,
      healthProbe: () async => healthy,
    ),
    secureSessionStore: secureStore,
    purge: LogoutDataPurge(
      localStore: localStore,
      secureSessionStore: secureStore,
    ),
  );

  setUp(() async {
    backing = {};
    _mockSecureStorage(backing);
    secureStore = SecureSessionStore();
    sqfliteFfiInit();
    database = LocalDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    localStore = LocalStore(database);
    await database.open();
    remote = _FakeRemote()..result = _session();
    hasNetwork = true;
    healthy = true;
  });

  tearDown(() async {
    await database.close();
  });

  test('login online persists the session in secure storage', () async {
    final repository = buildRepository();
    final session = await repository.login(
      email: '  ANA@Example.ORG ',
      password: 'stampgo123',
    );
    expect(session.accessToken, 'jwt-token');
    expect(remote.lastEmail, 'ana@example.org');
    expect(backing['auth.access_token'], 'jwt-token');

    final restored = await repository.restoreSession();
    expect(restored?.userId, 'usr-1');
  });

  test(
    'first login offline is refused and creates NO local session (P06)',
    () async {
      hasNetwork = false;
      final repository = buildRepository();

      await expectLater(
        repository.login(email: 'ana@example.org', password: 'stampgo123'),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.kind,
            'kind',
            AuthFailureKind.offlineNoNetwork,
          ),
        ),
      );
      expect(remote.calls, 0);
      expect(backing, isEmpty);
      expect(await repository.restoreSession(), isNull);
    },
  );

  test(
    'server down with network is REMOTE_UNAVAILABLE, never offline (P09)',
    () async {
      healthy = false;
      final repository = buildRepository();

      await expectLater(
        repository.register(
          fullName: 'Ana Uno',
          email: 'ana@example.org',
          password: 'stampgo123',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.kind,
            'kind',
            AuthFailureKind.remoteUnavailable,
          ),
        ),
      );
      expect(remote.calls, 0);
      expect(backing, isEmpty);
    },
  );

  test(
    'server validation 422 and conflict 409 map to fields (RF-003)',
    () async {
      final repository = buildRepository();

      remote.error = const AuthFailure(
        AuthFailureKind.validation,
        fieldErrors: {
          'password': 'La contraseña debe tener entre 8 y 72 caracteres.',
        },
      );
      await expectLater(
        repository.login(email: 'ana@example.org', password: 'stampgo123'),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.fieldErrors['password'],
            'password error',
            contains('8 y 72'),
          ),
        ),
      );

      remote.error = const AuthFailure(AuthFailureKind.emailConflict);
      await expectLater(
        repository.register(
          fullName: 'Ana Uno',
          email: 'ana@example.org',
          password: 'stampgo123',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.kind,
            'kind',
            AuthFailureKind.emailConflict,
          ),
        ),
      );
      expect(backing, isEmpty);
    },
  );

  test('invalid local input never reaches the server', () async {
    final repository = buildRepository();
    await expectLater(
      repository.login(email: 'bad', password: 'short'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.fieldErrors.keys,
          'fields',
          containsAll(['email', 'password']),
        ),
      ),
    );
    expect(remote.calls, 0);
  });

  test(
    'cold start restores a valid session with no network at all (P04)',
    () async {
      await secureStore.saveSession(
        const SecureSession(
          accessToken: 'jwt-token',
          userId: 'usr-1',
          email: 'ana@example.org',
          fullName: 'Ana Uno',
          expiresAtUtc: '2027-01-01T00:00:00Z',
        ),
      );
      hasNetwork = false; // restore must not consult the probe/network
      healthy = false;
      final repository = buildRepository();

      final restored = await repository.restoreSession(
        nowUtc: DateTime.utc(2026, 12, 15),
      );
      expect(restored?.email, 'ana@example.org');
    },
  );

  test(
    'expired stored session is cleared and reported as signed out',
    () async {
      await secureStore.saveSession(
        const SecureSession(
          accessToken: 'old-token',
          userId: 'usr-1',
          email: 'ana@example.org',
          fullName: 'Ana Uno',
          expiresAtUtc: '2026-01-01T00:00:00Z',
        ),
      );
      final repository = buildRepository();

      expect(
        await repository.restoreSession(nowUtc: DateTime.utc(2026, 12, 15)),
        isNull,
      );
      expect(backing, isEmpty);
    },
  );

  test(
    'logout warns pending count, purges everything, notifies server',
    () async {
      final repository = buildRepository();
      await repository.login(email: 'ana@example.org', password: 'stampgo123');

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

      expect(await repository.pendingSyncCount(), 1);
      final purgedPending = await repository.logout();
      expect(purgedPending, 1);
      expect(remote.logoutCalls, 1);
      expect(backing, isEmpty);
      expect(await localStore.findRosterEntry('evt-1', 'TOKEN-A'), isNull);
      expect(await repository.restoreSession(), isNull);
    },
  );
}
