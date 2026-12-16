import '../../../../core/config/app_config.dart';
import '../../../../core/connectivity/connectivity_probe.dart';
import '../../../../core/storage/local_database.dart';
import '../../../../core/storage/local_store.dart';
import '../../../../core/storage/secure_session_store.dart';
import '../../domain/event.dart';
import '../../domain/event_failure.dart';
import '../../domain/events_repository.dart';
import '../datasources/remote_events_datasource.dart';

/// Coordinates probe + remote API + `local-store`.
///
/// Reads: online refreshes persist the new snapshot atomically (P08);
/// any connectivity failure serves the previous complete snapshot with
/// its real `lastSyncedAt` (RF-009/RF-014) — a failed refresh never
/// empties or corrupts the cache (RN-13).
///
/// Writes (create / cutoff / roster download) are server-authoritative
/// (RF-015): without a healthy server they are refused with the real
/// cause and nothing is confirmed locally.
class EventsRepositoryImpl implements EventsRepository {
  EventsRepositoryImpl({
    required this.remote,
    required this.probe,
    required this.localStore,
    required this.secureSessionStore,
  });

  factory EventsRepositoryImpl.create(AppConfig config) {
    return EventsRepositoryImpl(
      remote: DioRemoteEventsDataSource.create(config),
      probe: ConnectivityProbe(config: config),
      localStore: LocalStore(LocalDatabase()),
      secureSessionStore: SecureSessionStore(),
    );
  }

  final RemoteEventsDataSource remote;
  final ConnectivityProbe probe;
  final LocalStore localStore;
  final SecureSessionStore secureSessionStore;

  DateTime _nowUtc() => DateTime.now().toUtc();

  Future<StampGoConnectivity> _safeCheck() async {
    try {
      return await probe.check();
    } catch (_) {
      // Plugin unavailable (e.g. widget tests): degrade to local reads.
      return StampGoConnectivity.offlineNoNetwork;
    }
  }

  Future<String> _accessToken() async {
    final session = await secureSessionStore.readSession();
    if (session == null) {
      throw const EventFailure(EventFailureKind.forbidden);
    }
    return session.accessToken;
  }

  @override
  Future<String?> currentUserId() async =>
      (await secureSessionStore.readSession())?.userId;

  Future<void> _requireHealthyServer() async {
    final state = await _safeCheck();
    if (state == StampGoConnectivity.offlineNoNetwork) {
      throw EventFailure(
        EventFailureKind.offlineNoNetwork,
        connectivity: state,
      );
    }
    if (state == StampGoConnectivity.remoteUnavailable) {
      throw EventFailure(
        EventFailureKind.remoteUnavailable,
        connectivity: state,
      );
    }
  }

  Future<T> _writeOrDegraded<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on EventFailure catch (failure) {
      if (failure.kind == EventFailureKind.remoteUnavailable) {
        final state = await _safeCheck();
        throw EventFailure(failure.kind, connectivity: state);
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------- reads

  @override
  Future<EventsReadResult> listEvents() async {
    final state = await _safeCheck();
    if (state == StampGoConnectivity.online) {
      try {
        final token = await _accessToken();
        final fresh = await remote.listEvents(token);
        final syncedAt = _nowUtc().toIso8601String();
        await localStore.replaceCachedEvents(
          events: [for (final event in fresh) event.toCacheRow(syncedAt)],
          syncedAtUtc: syncedAt,
        );
        return EventsReadResult(
          events: fresh,
          connectivity: state,
          fromCache: false,
          lastSyncedAt: DateTime.parse(syncedAt),
        );
      } on EventFailure {
        // Refresh failed: fall through to the intact local snapshot.
      }
    }
    return _cachedResult(state);
  }

  @override
  Future<EventsReadResult> getEvent(String eventId) async {
    final state = await _safeCheck();
    if (state == StampGoConnectivity.online) {
      try {
        final token = await _accessToken();
        final fresh = await remote.getEvent(eventId, token);
        final syncedAt = _nowUtc().toIso8601String();
        await localStore.upsertCachedEvent(
          event: fresh.toCacheRow(syncedAt),
          syncedAtUtc: syncedAt,
        );
        return EventsReadResult(
          events: [fresh],
          connectivity: state,
          fromCache: false,
          lastSyncedAt: DateTime.parse(syncedAt),
        );
      } on EventFailure catch (failure) {
        if (failure.kind == EventFailureKind.notFound) rethrow;
        // Any other refresh failure serves the cached copy when present.
      }
    }
    final cached = await _cachedEvents();
    final match = cached.where((event) => event.id == eventId).toList();
    if (match.isEmpty) {
      throw const EventFailure(EventFailureKind.notFound);
    }
    return EventsReadResult(
      events: match,
      connectivity: state,
      fromCache: true,
      lastSyncedAt: await lastSyncedAt(),
    );
  }

  Future<List<StampGoEvent>> _cachedEvents() async {
    final rows = await localStore.getCachedEvents();
    return rows.map(StampGoEvent.fromCacheRow).toList();
  }

  Future<EventsReadResult> _cachedResult(StampGoConnectivity state) async {
    return EventsReadResult(
      events: await _cachedEvents(),
      connectivity: state,
      fromCache: true,
      lastSyncedAt: await lastSyncedAt(),
    );
  }

  // --------------------------------------------------------------- writes

  @override
  Future<StampGoEvent> createEvent(EventDraft draft) async {
    final errors = draft.validate(_nowUtc());
    if (errors.isNotEmpty) {
      throw EventFailure(EventFailureKind.validation, fieldErrors: errors);
    }
    await _requireHealthyServer();
    final token = await _accessToken();
    final created = await _writeOrDegraded(
      () => remote.createEvent(draft, token),
    );
    await localStore.upsertCachedEvent(
      event: created.toCacheRow(_nowUtc().toIso8601String()),
      syncedAtUtc: _nowUtc().toIso8601String(),
    );
    return created;
  }

  @override
  Future<StampGoEvent> updateCutoff(
    String eventId,
    DateTime newCutoffAt,
  ) async {
    await _requireHealthyServer();
    final token = await _accessToken();
    final updated = await _writeOrDegraded(
      () => remote.updateCutoff(eventId, newCutoffAt, token),
    );
    await localStore.upsertCachedEvent(
      event: updated.toCacheRow(_nowUtc().toIso8601String()),
      syncedAtUtc: _nowUtc().toIso8601String(),
    );
    return updated;
  }

  @override
  Future<RosterDownload> downloadRoster(String eventId) async {
    await _requireHealthyServer();
    final token = await _accessToken();
    final (entries, _) = await _writeOrDegraded(
      () => remote.downloadRoster(eventId, token),
    );
    final downloadedAt = _nowUtc();
    // All-or-nothing: LocalStore replaces the roster in one transaction,
    // so a failure here leaves any previous roster untouched.
    await localStore.replaceRoster(
      eventId: eventId,
      entries: [for (final entry in entries) entry.toCacheRow(eventId)],
      syncedAtUtc: downloadedAt.toIso8601String(),
    );
    return RosterDownload(
      eventId: eventId,
      entries: entries,
      downloadedAt: downloadedAt,
    );
  }

  @override
  Future<List<RosterEntry>> cachedRoster(String eventId) async {
    final rows = await localStore.rosterEntries(eventId);
    return rows
        .map(
          (row) => RosterEntry(
            ticketId: row['ticket_id'] as String,
            qrToken: row['qr_token'] as String,
            shortCode: (row['short_code'] ?? '') as String,
            attendeeName: (row['attendee_name'] ?? '') as String,
            attendeeEmail: (row['attendee_email'] ?? '') as String,
            status: (row['status'] ?? 'ISSUED') as String,
            issuedAt: null,
            checkedInAt: row['checked_in_at'] == null
                ? null
                : DateTime.parse(row['checked_in_at'] as String).toUtc(),
          ),
        )
        .toList();
  }

  @override
  Future<DateTime?> lastSyncedAt({String? rosterEventId}) async {
    final raw = await localStore.lastSyncedAt(
      rosterEventId == null
          ? LocalStore.eventsResource
          : LocalStore.rosterResource(rosterEventId),
    );
    return raw == null ? null : DateTime.parse(raw).toUtc();
  }
}
