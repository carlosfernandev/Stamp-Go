import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/config/app_config.dart';
import '../../../core/connectivity/connectivity_probe.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';
import '../data/repositories/checkin_repository_impl.dart';
import '../domain/checkin_repository.dart';

/// Builds the camera preview. Injectable so widget tests can simulate
/// scans without a platform camera.
typedef ScannerBuilder =
    Widget Function(BuildContext context, void Function(String rawCode) onCode);

/// S06 · Escáner Check-in offline (RF-013/RF-016).
///
/// Every scanned string is treated as untrusted input and validated
/// locally against the downloaded roster (D01): a valid first scan
/// invalidates the ticket instantly and queues it `PENDING_SYNC`;
/// duplicates answer with the first check-in time without closing the
/// camera; alien/corrupt codes are rejected without touching disk.
/// Syncing drains the queue idempotently when the server is healthy
/// and leaves it intact otherwise (P07/P10).
class S06CheckinScannerScreen extends StatefulWidget {
  const S06CheckinScannerScreen({
    super.key,
    required this.config,
    required this.eventId,
    this.repository,
    this.probe,
    this.scannerBuilder,
  });

  final AppConfig config;
  final String eventId;
  final CheckinRepository? repository;
  final ConnectivityProbe? probe;
  final ScannerBuilder? scannerBuilder;

  @override
  State<S06CheckinScannerScreen> createState() =>
      _S06CheckinScannerScreenState();
}

class _S06CheckinScannerScreenState extends State<S06CheckinScannerScreen> {
  late final CheckinRepository _repository;
  RosterStats? _stats;
  ScanVerdict? _verdict;
  SyncOutcome? _syncOutcome;
  StampGoConnectivity? _connectivity;
  bool _handling = false;
  bool _syncing = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? CheckinRepositoryImpl.create(widget.config);
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final stats = await _repository.rosterStats(widget.eventId);
      if (mounted) {
        setState(() {
          _stats = stats;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
    final probe = widget.probe;
    if (probe != null) {
      try {
        final state = await probe.check();
        if (mounted) setState(() => _connectivity = state);
      } catch (_) {
        // Stats already loaded locally; banner stays unknown.
      }
    }
  }

  Future<void> _onCode(String rawCode) async {
    if (_handling) return;
    _handling = true;
    try {
      final verdict = await _repository.scan(
        eventId: widget.eventId,
        rawCode: rawCode,
      );
      if (!mounted) return;
      setState(() => _verdict = verdict);
      await _loadStats();
    } finally {
      _handling = false;
    }
  }

  Future<void> _sync() async {
    setState(() => _syncing = true);
    try {
      final outcome = await _repository.syncPending(widget.eventId);
      if (!mounted) return;
      setState(() {
        _syncOutcome = outcome;
        _connectivity = outcome.connectivity;
      });
      await _loadStats();
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Widget _defaultScanner(BuildContext context, void Function(String) onCode) {
    return MobileScanner(
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final raw = barcode.rawValue;
          if (raw != null && raw.isNotEmpty) {
            onCode(raw);
            break;
          }
        }
      },
    );
  }

  Widget _verdictPanel(StampGoSemanticColors tokens) {
    final verdict = _verdict!;
    final (icon, color, title) = switch (verdict.kind) {
      ScanVerdictKind.valid => (
        Icons.check_circle,
        tokens.verdictValid,
        'INGRESO VÁLIDO',
      ),
      ScanVerdictKind.duplicate => (
        Icons.cancel,
        tokens.verdictDuplicate,
        'TICKET YA UTILIZADO',
      ),
      ScanVerdictKind.invalid => (
        Icons.error_outline,
        tokens.verdictInvalid,
        'TICKET INVÁLIDO',
      ),
    };
    final checkedIn = verdict.checkedInAt?.toLocal();
    String two(int part) => part.toString().padLeft(2, '0');
    return Container(
      key: const Key('verdictPanel'),
      width: double.infinity,
      padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
      decoration: BoxDecoration(
        color: tokens.surfaceCard,
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(StampGoMetrics.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: StampGoMetrics.minActionGap),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: tokens.inkPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          if (verdict.attendeeName != null)
            Text(
              verdict.attendeeName!,
              style: TextStyle(color: tokens.inkPrimary),
            ),
          if (verdict.shortCode != null)
            Text(
              verdict.shortCode!,
              style: TextStyle(color: tokens.inkSecondary),
            ),
          if (verdict.kind == ScanVerdictKind.duplicate && checkedIn != null)
            Text(
              'Primer ingreso: ${two(checkedIn.hour)}:${two(checkedIn.minute)}:${two(checkedIn.second)}',
              style: TextStyle(color: tokens.inkSecondary),
            ),
          if (verdict.reason != null)
            Text(verdict.reason!, style: TextStyle(color: tokens.inkSecondary)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final stats = _stats;
    final hasRoster = stats != null && stats.total > 0;

    return StampGoScaffold(
      title: 'S06 · Escáner Check-in',
      config: widget.config,
      connectivityStatus: _connectivity,
      testTag: 'P03 · P05 · P07 · D01',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Ingresados: ${stats?.used ?? 0}/${stats?.total ?? 0}',
                      style: TextStyle(
                        color: tokens.inkPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: StampGoMetrics.minActionGap),
              Chip(
                label: Text('Pendientes sync: ${stats?.pendingSync ?? 0}'),
                avatar: const Icon(Icons.sync_problem_outlined, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Live counters stay tabular via the default text style of
          // the numbers above (monospace digits in the chip).
          if (!_loaded)
            const Center(child: CircularProgressIndicator())
          else if (!hasRoster)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
                child: Text(
                  'Sin padrón descargado para este evento. '
                  'Descarga el padrón cerrado desde S03 antes de operar '
                  'en puerta; aquí no se inventan veredictos.',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 300,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(StampGoMetrics.cardRadius),
                child: (widget.scannerBuilder ?? _defaultScanner)(
                  context,
                  _onCode,
                ),
              ),
            ),
            if (_verdict != null) ...[
              const SizedBox(height: 12),
              _verdictPanel(tokens),
            ],
          ],
          if (_syncOutcome?.message != null) ...[
            const SizedBox(height: 12),
            Text(
              _syncOutcome!.message!,
              style: TextStyle(color: tokens.inkSecondary),
            ),
          ],
          if (_syncOutcome != null && _syncOutcome!.message == null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Sincronizados: ${_syncOutcome!.applied} · '
                'Ya procesados: ${_syncOutcome!.alreadyProcessed} · '
                'Rechazados: ${_syncOutcome!.rejected}',
                style: TextStyle(color: tokens.inkSecondary),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: (_syncing || (stats?.pendingSync ?? 0) == 0)
                ? null
                : _sync,
            icon: _syncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            label: const Text('Sincronizar ahora'),
          ),
        ],
      ),
    );
  }
}
