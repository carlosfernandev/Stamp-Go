import 'package:uuid/uuid.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/connectivity/connectivity_probe.dart';
import '../../../../core/storage/local_database.dart';
import '../../../../core/storage/local_store.dart';
import '../../../../core/storage/secure_session_store.dart';
import '../../domain/checkin_repository.dart';
import '../../domain/qr_payload.dart';
import '../datasources/remote_checkin_datasource.dart';

/// Gate scan + queue sync coordination.
///
/// Scanning is 100% local (P03/P05): the payload is validated
/// defensively **before** touching disk, then looked up by the exact
/// indexed `(event_id, qr_token)` pair; a valid first scan flips
/// `ISSUED → USED` and enqueues `PENDING_SYNC` in one transaction
/// (STG-09). Syncing is the only remote step and is idempotent
/// server-side (STG-07): reconnecting drains the queue to `SYNCED`
/// without losing or duplicating check-ins (P07/P10).
class CheckinRepositoryImpl implements CheckinRepository {
  CheckinRepositoryImpl({
    required this.remote,
    required this.probe,
    required this.localStore,
    required this.secureSessionStore,
    String Function()? operationIdGenerator,
    DateTime Function()? clock,
  }) : _newOperationId = operationIdGenerator ?? const Uuid().v4,
       _clock = clock ?? (() => DateTime.now().toUtc());

  factory CheckinRepositoryImpl.create(AppConfig config) {
    return CheckinRepositoryImpl(
      remote: DioRemoteCheckinDataSource.create(config),
      probe: ConnectivityProbe(config: config),
      localStore: LocalStore(LocalDatabase()),
      secureSessionStore: SecureSessionStore(),
    );
  }

  final RemoteCheckinDataSource remote;
  final ConnectivityProbe probe;
  final LocalStore localStore;
  final SecureSessionStore secureSessionStore;
  final String Function() _newOperationId;
  final DateTime Function() _clock;

  Future<StampGoConnectivity> _safeCheck() async {
    try {
      return await probe.check();
    } catch (_) {
      return StampGoConnectivity.offlineNoNetwork;
    }
  }

  @override
  Future<ScanVerdict> scan({
    required String eventId,
    required String rawCode,
  }) async {
    final parsed = parseQrPayload(rawCode);
    final payload = parsed.payload;
    if (payload == null) {
      return ScanVerdict(
        kind: ScanVerdictKind.invalid,
        reason: qrParseErrorMessage(parsed.error!),
      );
    }
    if (payload.eventId != eventId) {
      return const ScanVerdict(
        kind: ScanVerdictKind.invalid,
        reason: 'Este QR pertenece a otro evento.',
      );
    }

    final entry = await localStore.findRosterEntry(eventId, payload.qrToken);
    if (entry == null || entry['ticket_id'] != payload.ticketId) {
      return const ScanVerdict(
        kind: ScanVerdictKind.invalid,
        reason: 'Este ticket no pertenece al padrón de este evento.',
      );
    }
    final attendeeName = entry['attendee_name'] as String?;
    final shortCode = entry['short_code'] as String?;

    final checkedInAt = _clock().toUtc();
    final applied = await localStore.markRosterEntryUsed(
      eventId: eventId,
      qrToken: payload.qrToken,
      operationId: _newOperationId(),
      checkedInAtUtc: checkedInAt.toIso8601String(),
    );
    if (applied) {
      return ScanVerdict(
        kind: ScanVerdictKind.valid,
        attendeeName: attendeeName,
        shortCode: shortCode,
        checkedInAt: checkedInAt,
      );
    }
    final current = await localStore.findRosterEntry(eventId, payload.qrToken);
    return ScanVerdict(
      kind: ScanVerdictKind.duplicate,
      attendeeName: attendeeName,
      shortCode: shortCode,
      checkedInAt: current?['checked_in_at'] == null
          ? null
          : DateTime.parse(current!['checked_in_at'] as String).toUtc(),
      reason: 'Este ticket ya fue utilizado.',
    );
  }

  @override
  Future<RosterStats> rosterStats(String eventId) async {
    final entries = await localStore.rosterEntries(eventId);
    final used = entries.where((e) => e['status'] == 'USED').length;
    final queue = await localStore.pendingSyncQueue();
    final pending = queue.where((row) => row['event_id'] == eventId).length;
    return RosterStats(total: entries.length, used: used, pendingSync: pending);
  }

  @override
  Future<SyncOutcome> syncPending(String eventId) async {
    final queue = (await localStore.pendingSyncQueue())
        .where((row) => row['event_id'] == eventId)
        .toList();
    if (queue.isEmpty) {
      return SyncOutcome(
        applied: 0,
        alreadyProcessed: 0,
        rejected: 0,
        connectivity: await _safeCheck(),
      );
    }

    final state = await _safeCheck();
    if (state != StampGoConnectivity.online) {
      return SyncOutcome(
        applied: 0,
        alreadyProcessed: 0,
        rejected: 0,
        connectivity: state,
        message: state == StampGoConnectivity.offlineNoNetwork
            ? 'Sin conexión: los ingresos quedan guardados en el '
                  'teléfono y se sincronizarán al reconectar.'
            : 'Servidor no disponible: los ingresos quedan guardados '
                  'en el teléfono y se sincronizarán al recuperarse.',
      );
    }

    final session = await secureSessionStore.readSession();
    if (session == null) {
      return SyncOutcome(
        applied: 0,
        alreadyProcessed: 0,
        rejected: 0,
        connectivity: state,
        message: 'Sin sesión activa: inicia sesión para sincronizar.',
      );
    }

    final records = [
      for (final row in queue)
        CheckinSyncRecord(
          operationId: row['operation_id'] as String,
          ticketId: row['ticket_id'] as String,
          qrToken: row['qr_token'] as String,
          checkedInAt: DateTime.parse(row['checked_in_at'] as String).toUtc(),
        ),
    ];

    try {
      final result = await remote.sync(eventId, session.accessToken, records);
      await localStore.markSyncConfirmed([
        ...result.appliedOperationIds,
        ...result.alreadyProcessedOperationIds,
      ]);
      await localStore.recordSyncRejections(result.rejectedReasons);
      await localStore.touchSyncedAt(
        LocalStore.rosterResource(eventId),
        DateTime.now().toUtc().toIso8601String(),
      );
      return SyncOutcome(
        applied: result.appliedOperationIds.length,
        alreadyProcessed: result.alreadyProcessedOperationIds.length,
        rejected: result.rejectedReasons.length,
        connectivity: state,
      );
    } on RemoteCheckinException catch (error) {
      final after = await _safeCheck();
      return SyncOutcome(
        applied: 0,
        alreadyProcessed: 0,
        rejected: queue.length,
        connectivity: after,
        message: error.message,
      );
    }
  }
}
