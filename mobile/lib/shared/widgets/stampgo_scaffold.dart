import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/connectivity/connectivity_probe.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/stampgo_tokens.dart';
import 'connectivity_banner.dart';

/// Shared responsive scaffold for StampGo screens (`S01`–`S06`).
class StampGoScaffold extends StatelessWidget {
  const StampGoScaffold({
    super.key,
    required this.title,
    required this.config,
    required this.body,
    this.showBackToEvents = true,
    this.bottomNavigationBar,
    this.connectivityStatus,
    this.lastSyncedAt,
    this.testTag,
    this.onLogout,
  });

  final String title;
  final AppConfig config;
  final Widget body;
  final bool showBackToEvents;
  final Widget? bottomNavigationBar;

  /// Minimalist QA indicator (e.g. `P01 · P04`) shown discreetly in the header.
  final String? testTag;

  /// Communication world for the non-blocking banner (STG-10). When
  /// null, no banner is rendered (stub screens not yet wired).
  final StampGoConnectivity? connectivityStatus;

  /// `lastSyncedAt` shown next to the banner state (tabular seal).
  final DateTime? lastSyncedAt;

  /// When non-null, the app bar shows the account menu with
  /// «Cerrar sesión» (RF-005) — the entry point to the logout flow.
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(
        title: Text(title, overflow: TextOverflow.ellipsis),
        actions: [
          if (testTag != null)
            Center(
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: tokens.borderControl.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  testTag!,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                    color: tokens.borderControl,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          if (onLogout != null)
            PopupMenuButton<String>(
              tooltip: 'Cuenta',
              onSelected: (value) {
                if (value == 'logout') onLogout!();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'logout',
                  child: ListTile(
                    leading: Icon(Icons.logout),
                    title: Text('Cerrar sesión'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          if (showBackToEvents)
            IconButton(
              tooltip: 'Ir a Eventos',
              icon: const Icon(Icons.home_outlined),
              onPressed: () => context.go(AppRoutes.events),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!config.isValid)
              Container(
                width: double.infinity,
                color: tokens.inkPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: StampGoMetrics.pagePadding,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: tokens.inkOnAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        config.configError ?? 'Configuración inválida',
                        style: TextStyle(color: tokens.inkOnAccent),
                      ),
                    ),
                  ],
                ),
              ),
            if (connectivityStatus != null)
              ConnectivityBanner(
                status: connectivityStatus!,
                lastSyncedAt: lastSyncedAt,
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
                child: body,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
