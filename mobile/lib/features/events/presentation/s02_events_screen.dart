import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';

/// S02 · Explorar y Mis Eventos (stub navegable para STG-12).
class S02EventsScreen extends StatelessWidget {
  const S02EventsScreen({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return StampGoScaffold(
      title: 'S02 · Eventos',
      config: config,
      showBackToEvents: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
              child: Text(
                'Catálogo de eventos y organización (STG-12).',
                style: TextStyle(color: context.tokens.inkPrimary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.eventManage),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('S03 · Crear / Administrar Evento'),
          ),
          const SizedBox(height: StampGoMetrics.minActionGap),
          OutlinedButton.icon(
            onPressed: () => context.push(AppRoutes.eventDetail('demo-event')),
            icon: const Icon(Icons.event_note_outlined),
            label: const Text('S04 · Detalle y Pago Simulado'),
          ),
          const SizedBox(height: StampGoMetrics.minActionGap),
          OutlinedButton.icon(
            onPressed: () => context.go(AppRoutes.auth),
            icon: const Icon(Icons.logout),
            label: const Text('Volver a S01 · Acceso'),
          ),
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
