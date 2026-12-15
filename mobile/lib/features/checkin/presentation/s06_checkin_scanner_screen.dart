import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';

/// S06 · Escáner Check-in Offline (stub navegable para STG-15).
class S06CheckinScannerScreen extends StatelessWidget {
  const S06CheckinScannerScreen({
    super.key,
    required this.config,
    required this.eventId,
  });

  final AppConfig config;
  final String eventId;

  @override
  Widget build(BuildContext context) {
    return StampGoScaffold(
      title: 'S06 · Escáner Check-in',
      config: config,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
              child: Text(
                'Escáner QR de puerta offline para evento $eventId (STG-15).',
                style: TextStyle(color: context.tokens.inkPrimary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.go(AppRoutes.events),
            child: const Text('Volver a S02 · Eventos'),
          ),
        ],
      ),
    );
  }
}
