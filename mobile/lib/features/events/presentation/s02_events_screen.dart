import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/connectivity/connectivity_probe.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';
import '../../auth/data/repositories/auth_repository_impl.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/logout_flow.dart';
import '../data/repositories/events_repository_impl.dart';
import '../domain/event.dart';
import '../domain/events_repository.dart';

/// Formats integer cents as `$X.XX` without binary floating point.
String formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  return '$sign\$${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}

/// S02 · Explorar / Organizados por mí (RF-009).
///
/// Online: refreshes from the server and persists the snapshot (P08).
/// Offline/server-down: navigates the complete local cache with banner
/// and real `lastSyncedAt`; a failed refresh keeps the old snapshot.
class S02EventsScreen extends StatefulWidget {
  const S02EventsScreen({
    super.key,
    required this.config,
    this.repository,
    this.authRepository,
  });

  final AppConfig config;
  final EventsRepository? repository;
  final AuthRepository? authRepository;

  @override
  State<S02EventsScreen> createState() => _S02EventsScreenState();
}

class _S02EventsScreenState extends State<S02EventsScreen> {
  late final EventsRepository _repository;
  late final AuthRepository _authRepository;
  EventsReadResult? _result;
  String? _currentUserId;
  bool _loading = true;
  bool _onlyMine = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? EventsRepositoryImpl.create(widget.config);
    _authRepository =
        widget.authRepository ?? AuthRepositoryImpl.create(widget.config);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final result = await _repository.listEvents();
      final userId = await _repository.currentUserId();
      if (!mounted) return;
      setState(() {
        _result = result;
        _currentUserId = userId;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _result = const EventsReadResult(
          events: [],
          connectivity: StampGoConnectivity.offlineNoNetwork,
          fromCache: true,
          lastSyncedAt: null,
        );
        _loading = false;
      });
    }
  }

  List<StampGoEvent> get _visible {
    final all = _result?.events ?? const <StampGoEvent>[];
    final query = _query.trim().toLowerCase();
    return all.where((event) {
      if (_onlyMine && event.creatorId != _currentUserId) return false;
      if (query.isEmpty) return true;
      return event.title.toLowerCase().contains(query) ||
          event.location.toLowerCase().contains(query);
    }).toList();
  }

  void _openEvent(StampGoEvent event) {
    if (event.creatorId == _currentUserId) {
      context.push(AppRoutes.eventManageFor(event.id));
    } else {
      context.push(AppRoutes.eventDetail(event.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final visible = _visible;
    final now = DateTime.now().toUtc();

    return StampGoScaffold(
      title: 'S02 · Eventos',
      config: widget.config,
      showBackToEvents: false,
      connectivityStatus: _result?.connectivity,
      lastSyncedAt: _result?.lastSyncedAt,
      testTag: 'P02 · P08',
      onLogout: () => confirmAndLogout(context, _authRepository),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Explorar')),
              ButtonSegment(value: true, label: Text('Organizados por mí')),
            ],
            selected: {_onlyMine},
            onSelectionChanged: (selection) =>
                setState(() => _onlyMine = selection.single),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('eventSearchField'),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Buscar eventos o lugares',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  _loading ? 'Cargando eventos…' : '${visible.length} eventos',
                  style: TextStyle(color: tokens.inkSecondary),
                ),
              ),
              IconButton(
                tooltip: 'Refrescar',
                icon: const Icon(Icons.refresh),
                onPressed: _loading ? null : _load,
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.eventManage),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Crear evento'),
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                _result != null && _result!.fromCache && _result!.events.isEmpty
                    ? 'Sin eventos en la copia local. En cuanto recuperes '
                          'conexión, refresca para descargar el catálogo.'
                    : 'No hay eventos para mostrar.',
                style: TextStyle(color: tokens.inkSecondary),
              ),
            )
          else
            for (final event in visible) ...[
              Builder(
                builder: (context) {
                  final status = event.statusAt(now);
                  final isOpen = status == 'OPEN';
                  final isOwner = event.creatorId == _currentUserId;
                  return Card(
                    child: InkWell(
                      onTap: () => _openEvent(event),
                      child: Padding(
                        padding: const EdgeInsets.all(
                          StampGoMetrics.pagePadding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    event.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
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
                                    color: isOpen
                                        ? tokens.surfaceBg
                                        : tokens.inkPrimary,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: tokens.borderControl,
                                    ),
                                  ),
                                  child: Text(
                                    status,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isOpen
                                          ? tokens.inkPrimary
                                          : tokens.inkOnAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${event.location} · '
                              '${event.startsAt.day.toString().padLeft(2, '0')}/'
                              '${event.startsAt.month.toString().padLeft(2, '0')}',
                              style: TextStyle(color: tokens.inkSecondary),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Entrada:',
                                  style: TextStyle(color: tokens.inkSecondary),
                                ),
                                Text(
                                  event.isFree
                                      ? 'Gratis'
                                      : '${formatCents(event.basePriceCents)} (+8%)',
                                  style: TextStyle(
                                    color: tokens.inkPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  '· Cupos: ${event.issuedCount}/${event.capacity}',
                                  style: TextStyle(
                                    color: tokens.inkSecondary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () => context.push(
                                      AppRoutes.eventDetail(event.id),
                                    ),
                                    child: const Text('Ver detalle'),
                                  ),
                                ),
                                if (isOwner) ...[
                                  const SizedBox(
                                    width: StampGoMetrics.minActionGap,
                                  ),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => context.push(
                                        AppRoutes.eventManageFor(event.id),
                                      ),
                                      child: const Text('Administrar'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) context.go(AppRoutes.tickets);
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
