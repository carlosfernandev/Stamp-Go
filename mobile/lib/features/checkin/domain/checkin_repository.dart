import '../../../core/connectivity/connectivity_probe.dart';

enum ScanVerdictKind { valid, duplicate, invalid }

/// Immediate gate verdict for one scanned code (RF-013/D01). Invalid
/// verdicts never wrote anything to disk; duplicate verdicts carry the
/// first check-in time; valid verdicts already mutated the local
/// roster + queue atomically.
class ScanVerdict {
  const ScanVerdict({
    required this.kind,
    this.attendeeName,
    this.shortCode,
    this.checkedInAt,
    this.reason,
  });

  final ScanVerdictKind kind;
  final String? attendeeName;
  final String? shortCode;
  final DateTime? checkedInAt;

  /// Human explanation for invalid verdicts.
  final String? reason;
}

/// Live gate counters for the event's downloaded roster.
class RosterStats {
  const RosterStats({
    required this.total,
    required this.used,
    required this.pendingSync,
  });

  final int total;
  final int used;
  final int pendingSync;
}

/// One queued check-in ready to sync (mirrors the STG-07 record shape).
class CheckinSyncRecord {
  const CheckinSyncRecord({
    required this.operationId,
    required this.ticketId,
    required this.qrToken,
    required this.checkedInAt,
  });

  final String operationId;
  final String ticketId;
  final String qrToken;
  final DateTime checkedInAt;
}

/// Result of one `PENDING_SYNC → SYNCED` reconciliation attempt.
/// A degraded connectivity means the queue simply persists (P07/P10).
class SyncOutcome {
  const SyncOutcome({
    required this.applied,
    required this.alreadyProcessed,
    required this.rejected,
    required this.connectivity,
    this.message,
  });

  final int applied;
  final int alreadyProcessed;
  final int rejected;
  final StampGoConnectivity connectivity;
  final String? message;

  bool get isDegraded => connectivity != StampGoConnectivity.online;
}

/// Check-in use cases (domain contract). Scanning is 100% local
/// against the downloaded roster; syncing is the only remote step.
abstract class CheckinRepository {
  /// Validates [rawCode] defensively, then against the downloaded
  /// roster: first valid scan → `USED` + `PENDING_SYNC` atomically.
  Future<ScanVerdict> scan({required String eventId, required String rawCode});

  Future<RosterStats> rosterStats(String eventId);

  /// Sends the pending queue to the server (STG-07 idempotent
  /// contract) and marks confirmed rows `SYNCED`. Offline or
  /// server-down leaves the queue untouched.
  Future<SyncOutcome> syncPending(String eventId);
}
