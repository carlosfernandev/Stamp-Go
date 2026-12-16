import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/connectivity/connectivity_probe.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';
import '../../tickets/data/repositories/tickets_repository_impl.dart';
import '../../tickets/domain/test_card.dart';
import '../../tickets/domain/ticket_failure.dart';
import '../../tickets/domain/tickets_repository.dart';
import '../data/repositories/events_repository_impl.dart';
import '../domain/event.dart';
import '../domain/event_failure.dart';
import '../domain/events_repository.dart';
import 's02_events_screen.dart' show formatCents;
import 'widgets/event_form.dart' show formatEventDateTime;
import 'widgets/purchase_form.dart';

/// S04 · Detalle del Evento y Pago Simulado 8% (RF-009 a RF-011).
///
/// The detail reads from cache offline; issuance always requires a
/// healthy server (RF-015) — no fake QR is ever created locally. The
/// breakdown preview uses the same integer-cents rule as the server,
/// and a 201 persists the ticket immediately for offline viewing in S05.
class S04EventDetailScreen extends StatefulWidget {
  const S04EventDetailScreen({
    super.key,
    required this.config,
    required this.eventId,
    this.eventsRepository,
    this.ticketsRepository,
  });

  final AppConfig config;
  final String eventId;
  final EventsRepository? eventsRepository;
  final TicketsRepository? ticketsRepository;

  @override
  State<S04EventDetailScreen> createState() => _S04EventDetailScreenState();
}

class _S04EventDetailScreenState extends State<S04EventDetailScreen> {
  final _cardNumber = TextEditingController();
  final _holder = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();

  late final EventsRepository _eventsRepository;
  late final TicketsRepository _ticketsRepository;
  StampGoEvent? _event;
  StampGoConnectivity? _connectivity;
  DateTime? _lastSyncedAt;
  String? _notice;
  Map<String, String> _fieldErrors = const {};
  bool _busy = false;
  bool _loading = true;
  bool _issued = false;

  @override
  void initState() {
    super.initState();
    _eventsRepository =
        widget.eventsRepository ?? EventsRepositoryImpl.create(widget.config);
    _ticketsRepository =
        widget.ticketsRepository ?? TicketsRepositoryImpl.create(widget.config);
    _load();
  }

  @override
  void dispose() {
    _cardNumber.dispose();
    _holder.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final result = await _eventsRepository.getEvent(widget.eventId);
      if (!mounted) return;
      setState(() {
        _event = result.events.first;
        _connectivity = result.connectivity;
        _lastSyncedAt = result.lastSyncedAt;
        _loading = false;
      });
    } on EventFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _notice = failure.message ?? 'Evento no disponible.';
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _closedOrFull {
    final event = _event;
    if (event == null) return true;
    return event.statusAt(DateTime.now().toUtc()) == 'CUTOFF_CLOSED' ||
        event.remainingCapacity <= 0;
  }

  Future<void> _issue() async {
    final event = _event;
    if (event == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (event.isFree) {
        await _ticketsRepository.issueFreeTicket(
          eventId: event.id,
          eventTitle: event.title,
          eventLocation: event.location,
          eventStartsAtIso: event.startsAt.toIso8601String(),
        );
        if (mounted) _onIssued(event);
        return;
      }
      final errors = TestCardValidator.validate(
        cardNumber: _cardNumber.text,
        holder: _holder.text,
        expiry: _expiry.text,
        cvv: _cvv.text,
      );
      if (errors.isNotEmpty) {
        setState(() => _fieldErrors = errors);
        return;
      }
      final outcome = await _ticketsRepository.purchaseTicket(
        eventId: event.id,
        eventTitle: event.title,
        eventLocation: event.location,
        eventStartsAtIso: event.startsAt.toIso8601String(),
        cardNumber: _cardNumber.text,
        cardHolder: _holder.text,
        expiry: _expiry.text,
        cvv: _cvv.text,
        expectedTotalCents: event.totalAmountCents,
      );
      if (!mounted) return;
      if (outcome.isApproved) {
        _onIssued(event, paymentTotal: outcome.payment?.totalAmountCents);
      } else {
        setState(() => _notice = outcome.declinedMessage);
      }
    } on TicketFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = failure.fieldErrors;
        _notice = switch (failure.kind) {
          TicketFailureKind.validation => 'Revisa los campos marcados.',
          TicketFailureKind.offlineNoNetwork ||
          TicketFailureKind.remoteUnavailable => failure.degradedMessage,
          _ => failure.message ?? 'La emisión no se pudo completar.',
        };
      });
    } catch (_) {
      if (mounted) {
        setState(() => _notice = 'La emisión no se pudo completar.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onIssued(StampGoEvent event, {int? paymentTotal}) {
    setState(() {
      _issued = true;
      _notice =
          '¡Ticket emitido! Ya lo puedes ver en Mis Tickets, '
          'incluso sin conexión.';
      _event = StampGoEvent(
        id: event.id,
        creatorId: event.creatorId,
        title: event.title,
        description: event.description,
        location: event.location,
        modality: event.modality,
        basePriceCents: event.basePriceCents,
        feeAmountCents: event.feeAmountCents,
        totalAmountCents: event.totalAmountCents,
        capacity: event.capacity,
        issuedCount: event.issuedCount + 1,
        remainingCapacity: event.remainingCapacity - 1,
        startsAt: event.startsAt,
        originalCutoffAt: event.originalCutoffAt,
        cutoffAt: event.cutoffAt,
        status: event.status,
      );
    });
  }

  Widget _noticeBox(StampGoSemanticColors tokens) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
    decoration: BoxDecoration(
      color: tokens.surfaceCard,
      border: Border.all(color: tokens.borderControl),
      borderRadius: BorderRadius.circular(StampGoMetrics.cardRadius),
    ),
    child: Text(_notice!, style: TextStyle(color: tokens.inkPrimary)),
  );

  Widget _row(String label, String value, StampGoSemanticColors tokens) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: tokens.inkSecondary)),
          ),
          Text(
            value,
            style: TextStyle(
              color: tokens.inkPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final event = _event;
    return StampGoScaffold(
      title: 'S04 · Detalle del Evento',
      config: widget.config,
      connectivityStatus: _connectivity,
      lastSyncedAt: _lastSyncedAt,
      testTag: 'P02 · P06 · D02',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (event == null)
            Text(
              _notice ?? 'Evento no disponible.',
              style: TextStyle(color: tokens.inkSecondary),
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: tokens.inkPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color:
                                event.statusAt(DateTime.now().toUtc()) == 'OPEN'
                                ? tokens.surfaceBg
                                : tokens.inkPrimary,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: tokens.borderControl),
                          ),
                          child: Text(
                            event.statusAt(DateTime.now().toUtc()),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color:
                                  event.statusAt(DateTime.now().toUtc()) ==
                                      'OPEN'
                                  ? tokens.inkPrimary
                                  : tokens.inkOnAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      event.location,
                      style: TextStyle(color: tokens.inkSecondary),
                    ),
                    const SizedBox(height: 8),
                    _row(
                      'Inicio',
                      formatEventDateTime(event.startsAt.toLocal()),
                      tokens,
                    ),
                    _row(
                      'Corte de inscripciones',
                      formatEventDateTime(event.cutoffAt.toLocal()),
                      tokens,
                    ),
                    _row(
                      'Inscritos',
                      '${event.issuedCount}/${event.capacity}',
                      tokens,
                    ),
                    _row(
                      'Estado',
                      event.statusAt(DateTime.now().toUtc()),
                      tokens,
                    ),
                    if (event.isPaid) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Resumen económico (centavos enteros)',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: tokens.inkPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _row(
                        'Precio base',
                        formatCents(event.basePriceCents),
                        tokens,
                      ),
                      _row(
                        'Comisión 8%',
                        formatCents(event.feeAmountCents),
                        tokens,
                      ),
                      _row(
                        'Total',
                        formatCents(event.totalAmountCents),
                        tokens,
                      ),
                    ] else
                      _row('Precio', 'Gratis', tokens),
                  ],
                ),
              ),
            ),
            if (_closedOrFull && !_issued) ...[
              const SizedBox(height: 12),
              _noticeBoxFor(
                tokens,
                event.statusAt(DateTime.now().toUtc()) == 'CUTOFF_CLOSED'
                    ? 'La lista de participantes ya cerró (fecha de corte cumplida).'
                    : 'El evento no tiene cupos disponibles.',
              ),
            ],
            if (_notice != null) ...[
              const SizedBox(height: 12),
              _noticeBox(tokens),
            ],
            if (event.isPaid && !_issued) ...[
              const SizedBox(height: 16),
              PurchaseForm(
                cardNumber: _cardNumber,
                holder: _holder,
                expiry: _expiry,
                cvv: _cvv,
                fieldErrors: _fieldErrors,
              ),
            ],
            const SizedBox(height: 20),
            if (_issued)
              FilledButton.icon(
                onPressed: () => context.go(AppRoutes.tickets),
                icon: const Icon(Icons.confirmation_number_outlined),
                label: const Text('Ver mi ticket en S05'),
              )
            else
              FilledButton.icon(
                onPressed: (_busy || _closedOrFull) ? null : _issue,
                icon: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.confirmation_number_outlined),
                label: Text(
                  _busy
                      ? 'Procesando…'
                      : event.isFree
                      ? 'Obtener ticket gratuito'
                      : 'Simular pago y emitir QR',
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _noticeBoxFor(StampGoSemanticColors tokens, String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
    decoration: BoxDecoration(
      color: tokens.surfaceCard,
      border: Border.all(color: tokens.borderControl),
      borderRadius: BorderRadius.circular(StampGoMetrics.cardRadius),
    ),
    child: Text(text, style: TextStyle(color: tokens.inkPrimary)),
  );
}
