import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';

/// S05 · Mis Tickets y Visor QR Offline (stub navegable para STG-14).
class S05MyTicketsScreen extends StatelessWidget {
  const S05MyTicketsScreen({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return StampGoScaffold(
      title: 'S05 · Mis Tickets',
      config: config,
      showBackToEvents: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
              child: Text(
                'Tickets propios y visor QR 100% offline (STG-14).',
                style: TextStyle(color: context.tokens.inkPrimary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.events),
            child: const Text('Volver a S02 · Eventos'),
          ),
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
