import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';

/// S04 · Detalle de Evento y Pago Simulado 8% (stub navegable para STG-13).
class S04EventDetailScreen extends StatelessWidget {
  const S04EventDetailScreen({
    super.key,
    required this.config,
    required this.eventId,
  });

  final AppConfig config;
  final String eventId;

  @override
  Widget build(BuildContext context) {
    return StampGoScaffold(
      title: 'S04 · Detalle del Evento',
      config: config,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
              child: Text(
                'Detalle del evento $eventId y pasarela simbólica +8% (STG-13).',
                style: TextStyle(color: context.tokens.inkPrimary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.go(AppRoutes.tickets),
            icon: const Icon(Icons.confirmation_number_outlined),
            label: const Text('Ir a S05 · Mis Tickets'),
          ),
          const SizedBox(height: StampGoMetrics.minActionGap),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.events),
            child: const Text('Volver a S02 · Eventos'),
          ),
        ],
      ),
    );
  }
}
