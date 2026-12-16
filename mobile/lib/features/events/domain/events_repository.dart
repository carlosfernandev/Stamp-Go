import '../../../core/connectivity/connectivity_probe.dart';
import 'event.dart';

/// Result of a catalog/detail read: fresh server data or the complete
/// local snapshot, always with the world it came from so the UI banner
/// and `lastSyncedAt` seal stay honest (RF-014).
class EventsReadResult {
  const EventsReadResult({
    required this.events,
    required this.connectivity,
    required this.fromCache,
    required this.lastSyncedAt,
  });

  final List<StampGoEvent> events;
  final StampGoConnectivity connectivity;
  final bool fromCache;

  /// Real `lastSyncedAt` of the served snapshot (null before first sync).
  final DateTime? lastSyncedAt;
}

/// Result of a closed-roster download (already persisted atomically).
class RosterDownload {
  const RosterDownload({
    required this.eventId,
    required this.entries,
    required this.downloadedAt,
  });

  final String eventId;
  final List<RosterEntry> entries;
  final DateTime downloadedAt;
}

/// Events use cases (domain contract): catalog reads with offline
/// fallback, and server-authoritative writes (create, cutoff adjust,
/// roster download) that never fake local success.
abstract class EventsRepository {
  /// Online: refresh from server and persist the snapshot. Offline or
  /// server-down: serve the complete cached snapshot (never partial).
  Future<EventsReadResult> listEvents();

  /// Single event, online-first with cache fallback for reads.
  Future<EventsReadResult> getEvent(String eventId);

  /// Creates an event on the server and caches the confirmed copy.
  Future<StampGoEvent> createEvent(EventDraft draft);

  /// Moves the cutoff (creator only, ±24 h vs the original). Returns
  /// the updated event as confirmed by the server.
  Future<StampGoEvent> updateCutoff(String eventId, DateTime newCutoffAt);

  /// Downloads the closed roster (creator + cutoff reached) and stores
  /// it atomically for offline gate use. Returns once fully persisted.
  Future<RosterDownload> downloadRoster(String eventId);

  /// `lastSyncedAt` of the cached catalog, or of a roster download when
  /// [rosterEventId] is given.
  Future<DateTime?> lastSyncedAt({String? rosterEventId});

  /// Roster entries already downloaded locally (offline-readable).
  Future<List<RosterEntry>> cachedRoster(String eventId);

  /// Signed-in user id from secure storage (creator filtering in S02).
  Future<String?> currentUserId();
}
