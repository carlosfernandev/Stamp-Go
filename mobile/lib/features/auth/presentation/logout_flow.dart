import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../domain/auth_repository.dart';

/// Shared logout flow (RF-005): warns the exact `PENDING_SYNC` count
/// before purging (D03), then always cleans local data and returns to
/// S01. Returns true when the session was actually closed.
Future<bool> confirmAndLogout(
  BuildContext context,
  AuthRepository repository,
) async {
  final pending = await repository.pendingSyncCount();
  if (!context.mounted) return false;
  if (pending > 0) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: Text(
          'Tienes $pending ingresos sin sincronizar. '
          'Si cierras sesión ahora se perderán. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return false;
  }
  await repository.logout();
  if (context.mounted) context.go(AppRoutes.auth);
  return true;
}
