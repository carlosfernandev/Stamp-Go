import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/connectivity/connectivity_probe.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';
import '../data/repositories/events_repository_impl.dart';
import '../domain/event.dart';
import '../domain/event_failure.dart';
import '../domain/events_repository.dart';
import 's02_events_screen.dart' show formatCents;
import 'widgets/event_form.dart';

/// S03 · Crear / Administrar Evento (RF-006 a RF-008).
///
/// Create mode (no [eventId]): validated form, server 422 mapped back
/// to fields without losing input. Manage mode: cutoff adjustment
/// (±24 h vs the original, creator only) and atomic closed-roster
/// download for offline gate use. Every write without a healthy server
/// is refused with the real cause (RF-015); an already-downloaded
/// roster stays readable offline.
class S03ManageEventScreen extends StatefulWidget {
  const S03ManageEventScreen({
    super.key,
    required this.config,
    this.eventId,
    this.repository,
    this.probe,
  });

  final AppConfig config;
  final String? eventId;
  final EventsRepository? repository;
  final ConnectivityProbe? probe;

  @override
  State<S03ManageEventScreen> createState() => _S03ManageEventScreenState();
}

class _S03ManageEventScreenState extends State<S03ManageEventScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _price = TextEditingController(text: '25.00');
  final _capacity = TextEditingController(text: '50');

  late final EventsRepository _repository;
  bool _isPaid = true;
  bool _busy = false;
  bool _loadingEvent = false;
  Map<String, String> _fieldErrors = const {};
  String? _notice;
  StampGoConnectivity? _connectivity;
  DateTime? _lastSyncedAt;
  StampGoEvent? _event;
  DateTime? _newCutoff;
  DateTime? _rosterDownloadedAt;
  late DateTime _startsAt;
  late DateTime _cutoffAt;

  bool get _isCreate => widget.eventId == null;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? EventsRepositoryImpl.create(widget.config);
    final now = DateTime.now();
    _startsAt = now.add(const Duration(days: 5));
    _cutoffAt = now.add(const Duration(days: 3));
    _init();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _price.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final probe = widget.probe;
    if (probe != null) {
      try {
        final state = await probe.check();
        if (mounted) setState(() => _connectivity = state);
      } catch (_) {
        // Banner unknown until the first operation reports a cause.
      }
    }
    if (_isCreate) return;
    setState(() => _loadingEvent = true);
    try {
      final result = await _repository.getEvent(widget.eventId!);
      final cached = await _repository.cachedRoster(widget.eventId!);
      final rosterSynced = await _repository.lastSyncedAt(
        rosterEventId: widget.eventId,
      );
      if (!mounted) return;
      setState(() {
        _event = result.events.first;
        _newCutoff = result.events.first.cutoffAt.toLocal();
        _connectivity = result.connectivity;
        _lastSyncedAt = result.lastSyncedAt;
        _rosterDownloadedAt = cached.isEmpty ? rosterSynced : rosterSynced;
        _loadingEvent = false;
      });
    } on EventFailure catch (failure) {
      if (mounted) {
        setState(() {
          _notice = failure.message ?? 'Evento no disponible.';
          _loadingEvent = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingEvent = false);
    }
  }

  void _showFailure(EventFailure failure) {
    setState(() {
      _connectivity = failure.connectivity ?? _connectivity;
      _fieldErrors = failure.fieldErrors;
      _notice = switch (failure.kind) {
        EventFailureKind.validation => 'Revisa los campos marcados.',
        EventFailureKind.forbidden =>
          'Solo el organizador creador puede realizar esta operación.',
        EventFailureKind.offlineNoNetwork ||
        EventFailureKind.remoteUnavailable => failure.degradedMessage,
        _ => failure.message ?? 'La operación no se pudo completar.',
      };
    });
  }

  int? get _priceCents => _isPaid ? parsePriceToCents(_price.text) : 0;

  Future<void> _create() async {
    final errors = <String, String>{};
    final cents = _priceCents;
    if (_isPaid && cents == null) {
      errors['basePriceCents'] = 'Ingresa un precio válido, por ejemplo 25.00.';
    }
    final capacity = int.tryParse(_capacity.text.trim());
    if (capacity == null) errors['capacity'] = 'Ingresa un cupo válido.';
    if (errors.isNotEmpty) {
      setState(() => _fieldErrors = {..._fieldErrors, ...errors});
      return;
    }
    final draft = EventDraft(
      title: _title.text,
      description: _description.text,
      location: _location.text,
      modality: _isPaid ? 'PAID' : 'FREE',
      basePriceCents: cents ?? 0,
      capacity: capacity!,
      startsAt: _startsAt.toUtc(),
      cutoffAt: _cutoffAt.toUtc(),
    );
    final localErrors = draft.validate(DateTime.now().toUtc());
    if (localErrors.isNotEmpty) {
      setState(() => _fieldErrors = localErrors);
      return;
    }
    setState(() => _busy = true);
    try {
      await _repository.createEvent(draft);
      if (mounted) context.go(AppRoutes.events);
    } on EventFailure catch (failure) {
      if (mounted) _showFailure(failure);
    } catch (_) {
      if (mounted) {
        setState(() => _notice = 'La creación no se pudo completar.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _adjustCutoff() async {
    final event = _event;
    final newCutoff = _newCutoff;
    if (event == null || newCutoff == null) return;
    setState(() => _busy = true);
    try {
      final updated = await _repository.updateCutoff(
        event.id,
        newCutoff.toUtc(),
      );
      if (!mounted) return;
      setState(() {
        _event = updated;
        _newCutoff = updated.cutoffAt.toLocal();
        _notice = 'Fecha de corte actualizada.';
        _fieldErrors = const {};
      });
    } on EventFailure catch (failure) {
      if (mounted) _showFailure(failure);
    } catch (_) {
      if (mounted) setState(() => _notice = 'El ajuste no se pudo completar.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadRoster() async {
    final event = _event;
    if (event == null) return;
    setState(() => _busy = true);
    try {
      final download = await _repository.downloadRoster(event.id);
      if (!mounted) return;
      setState(() {
        _rosterDownloadedAt = download.downloadedAt.toLocal();
        _lastSyncedAt = download.downloadedAt;
        _notice =
            'Padrón descargado (${download.entries.length} participantes).';
      });
    } on EventFailure catch (failure) {
      if (mounted) _showFailure(failure);
    } catch (_) {
      if (mounted) {
        setState(() => _notice = 'La descarga no se pudo completar.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _decoration(String label, String? field) =>
      InputDecoration(labelText: label, errorText: _fieldErrors[field]);

  Widget _noticeBox() {
    final tokens = context.tokens;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
      decoration: BoxDecoration(
        color: tokens.surfaceCard,
        border: Border.all(color: tokens.borderControl),
        borderRadius: BorderRadius.circular(StampGoMetrics.cardRadius),
      ),
      child: Text(_notice!, style: TextStyle(color: tokens.inkPrimary)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return StampGoScaffold(
      title: _isCreate ? 'S03 · Crear Evento' : 'S03 · Administrar Evento',
      config: widget.config,
      connectivityStatus: _connectivity,
      lastSyncedAt: _lastSyncedAt,
      testTag: 'P02 · P06 · P08',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_notice != null) ...[_noticeBox(), const SizedBox(height: 16)],
          if (_isCreate) ..._createForm(tokens) else ..._manageForm(tokens),
        ],
      ),
    );
  }

  List<Widget> _createForm(StampGoSemanticColors tokens) {
    final cents = _priceCents;
    final fee = (_isPaid && cents != null) ? (cents * 8 + 50) ~/ 100 : 0;
    return [
      TextField(
        key: const Key('eventTitleField'),
        controller: _title,
        decoration: _decoration('Título del evento', 'title'),
      ),
      const SizedBox(height: 12),
      TextField(
        key: const Key('eventLocationField'),
        controller: _location,
        decoration: _decoration('Lugar', 'location'),
      ),
      const SizedBox(height: 12),
      TextField(
        key: const Key('eventDescriptionField'),
        controller: _description,
        minLines: 2,
        maxLines: 4,
        decoration: _decoration('Descripción (opcional)', 'description'),
      ),
      const SizedBox(height: 12),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('Gratuito')),
          ButtonSegment(value: true, label: Text('Pagado')),
        ],
        selected: {_isPaid},
        onSelectionChanged: (selection) => setState(() {
          _isPaid = selection.single;
          _fieldErrors = {..._fieldErrors}..remove('basePriceCents');
        }),
      ),
      if (_isPaid) ...[
        const SizedBox(height: 12),
        TextField(
          key: const Key('eventPriceField'),
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _decoration('Precio base (\$)', 'basePriceCents'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Text(
          cents == null
              ? 'Comisión 8%: —'
              : 'Comisión 8%: ${formatCents(fee)} · '
                    'Total: ${formatCents(cents + fee)}',
          style: TextStyle(color: tokens.inkSecondary),
        ),
      ],
      const SizedBox(height: 12),
      TextField(
        key: const Key('eventCapacityField'),
        controller: _capacity,
        keyboardType: TextInputType.number,
        decoration: _decoration('Cupo máximo', 'capacity'),
      ),
      const SizedBox(height: 12),
      DateTimePickerField(
        label: 'Fecha y hora de inicio',
        value: _startsAt,
        onChanged: (value) => setState(() => _startsAt = value),
        errorText: _fieldErrors['startsAt'],
      ),
      const SizedBox(height: 12),
      DateTimePickerField(
        label: 'Fecha y hora de corte',
        value: _cutoffAt,
        onChanged: (value) => setState(() => _cutoffAt = value),
        errorText: _fieldErrors['cutoffAt'],
      ),
      const SizedBox(height: 20),
      FilledButton.icon(
        onPressed: _busy ? null : _create,
        icon: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.event_available),
        label: Text(_busy ? 'Creando…' : 'Crear evento'),
      ),
    ];
  }

  List<Widget> _manageForm(StampGoSemanticColors tokens) {
    final event = _event;
    if (_loadingEvent) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (event == null) {
      return [
        Text(
          _notice ?? 'Evento no disponible.',
          style: TextStyle(color: tokens.inkSecondary),
        ),
      ];
    }
    final now = DateTime.now().toUtc();
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: tokens.inkPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                '${event.statusAt(now)} · ${event.issuedCount}/${event.capacity} inscritos',
                style: TextStyle(color: tokens.inkSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                'Inicio: ${formatEventDateTime(event.startsAt.toLocal())}',
                style: TextStyle(color: tokens.inkSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                'Corte original: ${formatEventDateTime(event.originalCutoffAt.toLocal())}',
                style: TextStyle(color: tokens.inkSecondary),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      DateTimePickerField(
        label: 'Nueva fecha y hora de corte',
        value: _newCutoff ?? event.cutoffAt.toLocal(),
        onChanged: (value) => setState(() => _newCutoff = value),
        errorText: _fieldErrors['cutoffAt'],
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _busy ? null : _adjustCutoff,
        icon: const Icon(Icons.schedule),
        label: const Text('Ajustar fecha de corte'),
      ),
      const SizedBox(height: 20),
      if (_rosterDownloadedAt != null)
        Text(
          'Padrón descargado: ${formatEventDateTime(_rosterDownloadedAt!)}',
          style: TextStyle(color: tokens.inkSecondary),
        ),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: _busy ? null : _downloadRoster,
        icon: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.download),
        label: const Text('Descargar padrón cerrado'),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _rosterDownloadedAt == null
            ? null
            : () => context.push(AppRoutes.checkin(event.id)),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Abrir S06 · Escáner Check-in'),
      ),
    ];
  }
}
