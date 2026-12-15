import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';

/// S03 · Crear / Administrar Evento (stub navegable para STG-12).
class S03ManageEventScreen extends StatelessWidget {
  const S03ManageEventScreen({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return StampGoScaffold(
      title: 'S03 · Administrar Evento',
      config: config,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
              child: Text(
                'Gestión de evento, corte ±24 h y descarga de padrón (STG-12).',
                style: TextStyle(color: context.tokens.inkPrimary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.checkin('demo-event')),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Abrir S06 · Escáner Check-in'),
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
