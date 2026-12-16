import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/connectivity/connectivity_probe.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';
import '../data/repositories/tickets_repository_impl.dart';
import '../domain/ticket.dart';
import '../domain/ticket_failure.dart';
import '../domain/tickets_repository.dart';
import 'widgets/qr_ticket_viewer.dart';

/// S05 · Mis Tickets y visor QR 100% offline (RF-012).
///
/// The list is read **from disk only** — confirmed tickets persisted at
/// issuance (STG-13) — so it works in airplane mode, in any theme and
/// after a cold restart with no network refresh (P04/P05). An optional
/// online refresh replaces the snapshot atomically; its failure never
/// hides the local tickets.
class S05MyTicketsScreen extends StatefulWidget {
  const S05MyTicketsScreen({
    super.key,
    required this.config,
    this.repository,
    this.probe,
  });

  final AppConfig config;
  final TicketsRepository? repository;
  final ConnectivityProbe? probe;

  @override
  State<S05MyTicketsScreen> createState() => _S05MyTicketsScreenState();
}

class _S05MyTicketsScreenState extends State<S05MyTicketsScreen> {
  late final TicketsRepository _repository;
  List<StoredTicket> _tickets = const [];
  StoredTicket? _selected;
  StampGoConnectivity? _connectivity;
  DateTime? _lastSyncedAt;
  String? _notice;
  bool _loading = true;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? TicketsRepositoryImpl.create(widget.config);
    _loadLocal();
  }

  Future<void> _loadLocal() async {
    // Disk first: no network call gates the list or the QR viewer.
    final local = await _repository.myTickets();
    final synced = await _repository.lastSyncedAt();
    if (!mounted) return;
    setState(() {
      _tickets = local;
      _lastSyncedAt = synced;
      _loading = false;
    });
    final probe = widget.probe;
    if (probe != null) {
      try {
        final state = await probe.check();
        if (mounted) setState(() => _connectivity = state);
      } catch (_) {
        // Banner unknown; local tickets remain fully usable.
      }
    }
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      final fresh = await _repository.refreshMyTickets();
      if (!mounted) return;
      setState(() {
        _tickets = fresh;
        _notice = null;
      });
      await _loadLocal();
    } on TicketFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _notice = failure.degradedMessage;
        _connectivity = failure.connectivity ?? _connectivity;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _notice = 'No se pudo refrescar desde el servidor.');
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  String _dateLabel(DateTime? value) {
    if (value == null) return '';
    final local = value.toLocal();
    String two(int part) => part.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final selected = _selected;
    return StampGoScaffold(
      title: 'S05 · Mis Tickets',
      config: widget.config,
      showBackToEvents: false,
      connectivityStatus: _connectivity,
      lastSyncedAt: _lastSyncedAt,
      testTag: 'P04 · P05 · D03',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (selected != null) ...[
            FilledButton.icon(
              onPressed: () => setState(() => _selected = null),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Volver a Mis Tickets'),
            ),
            const SizedBox(height: 16),
            Text(
              selected.eventTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: tokens.inkPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${selected.eventLocation} · ${_dateLabel(selected.eventStartsAt)}',
              style: TextStyle(color: tokens.inkSecondary),
            ),
            const SizedBox(height: 16),
            QrTicketViewer(ticket: selected),
            const SizedBox(height: 8),
            Text(
              'Lienzo claro de alto contraste con zona silenciosa ≥ 4 módulos.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: tokens.inkSecondary),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tus tickets confirmados',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: tokens.inkPrimary),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: tokens.borderControl),
                  ),
                  child: Text(
                    '100% Offline',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: tokens.inkPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refrescar desde el servidor',
                  icon: _refreshing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                  onPressed: _refreshing ? null : _refresh,
                ),
              ],
            ),
            if (_notice != null) ...[
              const SizedBox(height: 8),
              Text(_notice!, style: TextStyle(color: tokens.inkSecondary)),
            ],
            const SizedBox(height: 8),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_tickets.isEmpty)
              Text(
                'Aún no tienes tickets confirmados. '
                'Cuando obtengas uno desde el detalle de un evento, '
                'aparecerá aquí incluso sin conexión.',
                style: TextStyle(color: tokens.inkSecondary),
              )
            else
              for (final ticket in _tickets) ...[
                Card(
                  child: InkWell(
                    onTap: () => setState(() => _selected = ticket),
                    child: Padding(
                      padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticket.eventTitle,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: tokens.inkPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${ticket.eventLocation} · ${_dateLabel(ticket.eventStartsAt)}',
                            style: TextStyle(color: tokens.inkSecondary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${ticket.shortCode} · ${ticket.status}',
                            style: TextStyle(color: tokens.inkPrimary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (index) {
          if (index == 0) context.go(AppRoutes.events);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            label: 'Eventos',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_outlined),
            label: 'Mis Tickets',
          ),
        ],
      ),
    );
  }
}
