import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/storage/local_database.dart';
import 'package:stampgo/core/storage/local_store.dart';
import 'package:stampgo/core/storage/secure_session_store.dart';
import 'package:stampgo/features/events/data/datasources/remote_events_datasource.dart';
import 'package:stampgo/features/events/data/repositories/events_repository_impl.dart';
import 'package:stampgo/features/events/domain/event.dart';
import 'package:stampgo/features/events/domain/event_failure.dart';

class _FakeRemote implements RemoteEventsDataSource {
  List<StampGoEvent> events = [];
  EventFailure? error;
  int calls = 0;
  List<RosterEntry> roster = [];
  EventFailure? rosterError;

  StampGoEvent _event(String id) => StampGoEvent(
    id: id,
    creatorId: 'usr-1',
    title: 'Festival Indie',
    description: 'Concierto',
    location: 'Quito',
    modality: 'FREE',
    basePriceCents: 0,
    feeAmountCents: 0,
    totalAmountCents: 0,
    capacity: 10,
    issuedCount: 0,
    remainingCapacity: 10,
    startsAt: DateTime.utc(2026, 12, 20),
    originalCutoffAt: DateTime.utc(2026, 12, 19),
    cutoffAt: DateTime.utc(2026, 12, 19),
    status: 'OPEN',
  );

  @override
  Future<List<StampGoEvent>> listEvents(String accessToken) async {
    calls++;
    if (error != null) throw error!;
    return events;
  }

  @override
  Future<StampGoEvent> getEvent(String eventId, String accessToken) async {
    calls++;
    if (error != null) throw error!;
    return _event(eventId);
  }

  @override
  Future<StampGoEvent> createEvent(EventDraft draft, String accessToken) async {
    calls++;
    if (error != null) throw error!;
    return draft.toEventStub('evt-new', 'usr-1');
  }

  @override
  Future<StampGoEvent> updateCutoff(
    String eventId,
    DateTime newCutoffAt,
    String accessToken,
  ) async {
    calls++;
    if (error != null) throw error!;
    final base = _event(eventId);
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
  Future<(List<RosterEntry>, DateTime)> downloadRoster(
    String eventId,
    String accessToken,
  ) async {
    calls++;
    if (rosterError != null) throw rosterError!;
    return (roster, DateTime.utc(2026, 12, 19));
  }
}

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

RosterEntry _entry(String ticketId, String qrToken) => RosterEntry(
  ticketId: ticketId,
  qrToken: qrToken,
  shortCode: 'STG-AAAAAA',
  attendeeName: 'Ana Uno',
  attendeeEmail: 'ana@example.org',
  status: 'ISSUED',
  issuedAt: DateTime.utc(2026, 12, 15),
  checkedInAt: null,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalDatabase database;
  late LocalStore localStore;
  late _FakeRemote remote;
  late bool hasNetwork;
  late bool healthy;

  EventsRepositoryImpl build() => EventsRepositoryImpl(
    remote: remote,
    probe: ConnectivityProbe(
      hasNetworkInterface: () async => hasNetwork,
      healthProbe: () async => healthy,
    ),
    localStore: localStore,
    secureSessionStore: SecureSessionStore(),
  );

  setUp(() async {
    _mockSecureStorage({});
    final secure = SecureSessionStore();
    await secure.saveSession(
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
    healthy = true;
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'online refresh persists; going offline serves the same snapshot (P08)',
    () async {
      final repository = build();
      final event = remote._event('evt-1');
      remote.events = [event];

      final online = await repository.listEvents();
      expect(online.fromCache, isFalse);
      expect(online.events.single.id, 'evt-1');
      expect(online.lastSyncedAt, isNotNull);

      hasNetwork = false; // airplane mode
      final offline = await repository.listEvents();
      expect(offline.fromCache, isTrue);
      expect(offline.connectivity, StampGoConnectivity.offlineNoNetwork);
      expect(offline.events.single.id, 'evt-1');
      expect(offline.lastSyncedAt, online.lastSyncedAt);
    },
  );

  test(
    'failed refresh keeps the previous snapshot and its real seal',
    () async {
      final repository = build();
      remote.events = [remote._event('evt-1')];
      final first = await repository.listEvents();

      remote.error = const EventFailure(EventFailureKind.remoteUnavailable);
      final afterFailure = await repository.listEvents();
      expect(afterFailure.fromCache, isTrue);
      expect(afterFailure.events.single.id, 'evt-1');
      expect(afterFailure.lastSyncedAt, first.lastSyncedAt);
    },
  );

  test(
    'create offline is refused with the real cause, nothing created (P06)',
    () async {
      final repository = build();
      hasNetwork = false;
      final draft = EventDraft(
        title: 'Nuevo Evento',
        description: '',
        location: 'Quito',
        modality: 'FREE',
        basePriceCents: 0,
        capacity: 10,
        startsAt: DateTime.now().toUtc().add(const Duration(days: 5)),
        cutoffAt: DateTime.now().toUtc().add(const Duration(days: 3)),
      );
      await expectLater(
        repository.createEvent(draft),
        throwsA(
          isA<EventFailure>().having(
            (f) => f.kind,
            'kind',
            EventFailureKind.offlineNoNetwork,
          ),
        ),
      );
      expect(remote.calls, 0);
      expect(await localStore.getCachedEvents(), isEmpty);
    },
  );

  test(
    'local draft validation refuses a past cutoff before any network',
    () async {
      final repository = build();
      final draft = EventDraft(
        title: 'Nuevo Evento',
        description: '',
        location: 'Quito',
        modality: 'FREE',
        basePriceCents: 0,
        capacity: 10,
        startsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
        cutoffAt: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
      );
      await expectLater(
        repository.createEvent(draft),
        throwsA(
          isA<EventFailure>().having(
            (f) => f.fieldErrors['cutoffAt'],
            'cutoffAt',
            contains('futura'),
          ),
        ),
      );
      expect(remote.calls, 0);
    },
  );

  test('cutoff 422 and 409 check-in conflict surface distinctly', () async {
    final repository = build();
    remote.error = const EventFailure(
      EventFailureKind.validation,
      fieldErrors: {
        'cutoffAt':
            'La fecha de corte no puede desplazarse más de 24 horas respecto a la fecha original.',
      },
    );
    await expectLater(
      repository.updateCutoff('evt-1', DateTime.utc(2026, 12, 25)),
      throwsA(
        isA<EventFailure>().having(
          (f) => f.fieldErrors['cutoffAt'],
          'cutoffAt',
          contains('24 horas'),
        ),
      ),
    );

    remote.error = const EventFailure(
      EventFailureKind.conflict,
      message: 'No se puede ajustar el corte: ya hay check-ins registrados',
    );
    await expectLater(
      repository.updateCutoff('evt-1', DateTime.utc(2026, 12, 20)),
      throwsA(
        isA<EventFailure>().having(
          (f) => f.message,
          'message',
          contains('check-ins registrados'),
        ),
      ),
    );
  });

  test('roster download persists atomically and is readable offline', () async {
    final repository = build();
    remote.roster = [_entry('tkt-1', 'TOKEN-A'), _entry('tkt-2', 'TOKEN-B')];

    final download = await repository.downloadRoster('evt-1');
    expect(download.entries.length, 2);
    expect(await localStore.findRosterEntry('evt-1', 'TOKEN-A'), isNotNull);

    hasNetwork = false;
    final cached = await repository.cachedRoster('evt-1');
    expect(cached.map((entry) => entry.ticketId), ['tkt-1', 'tkt-2']);
    expect(await repository.lastSyncedAt(rosterEventId: 'evt-1'), isNotNull);
  });

  test('roster before cutoff returns 409 and stores nothing partial', () async {
    final repository = build();
    remote.rosterError = const EventFailure(
      EventFailureKind.conflict,
      message:
          'El padrón definitivo solo está disponible tras cumplirse la fecha de corte',
    );
    await expectLater(
      repository.downloadRoster('evt-1'),
      throwsA(
        isA<EventFailure>().having(
          (f) => f.kind,
          'kind',
          EventFailureKind.conflict,
        ),
      ),
    );
    expect(await repository.cachedRoster('evt-1'), isEmpty);
    expect(
      await localStore.lastSyncedAt(LocalStore.rosterResource('evt-1')),
      isNull,
    );
  });

  test(
    'download interrupting mid-write keeps the previous roster (STG-09)',
    () async {
      final repository = build();
      remote.roster = [_entry('tkt-1', 'TOKEN-A')];
      await repository.downloadRoster('evt-1');

      // A corrupted second batch (duplicate token breaks the unique index
      // inside the store transaction) must not clobber the good roster.
      remote.roster = [_entry('tkt-2', 'TOKEN-B'), _entry('tkt-3', 'TOKEN-B')];
      await expectLater(repository.downloadRoster('evt-1'), throwsA(anything));
      final cached = await repository.cachedRoster('evt-1');
      expect(cached.map((entry) => entry.ticketId), ['tkt-1']);
    },
  );
}
