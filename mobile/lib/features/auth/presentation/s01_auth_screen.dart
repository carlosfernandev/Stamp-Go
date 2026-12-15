import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';

/// S01 · Acceso y Registro (stub navegable para STG-11).
class S01AuthScreen extends StatelessWidget {
  const S01AuthScreen({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return StampGoScaffold(
      title: 'S01 · Acceso StampGo',
      config: config,
      showBackToEvents: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bienvenido a StampGo',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: tokens.inkPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Esqueleto S01 listo para autenticación y sesión offline (STG-11).',
                    style: TextStyle(color: tokens.inkSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.go(AppRoutes.events),
            icon: const Icon(Icons.login),
            label: const Text('Continuar a S02 · Eventos'),
          ),
        ],
      ),
    );
  }
}
