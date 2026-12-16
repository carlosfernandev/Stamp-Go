import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/connectivity/connectivity_probe.dart';
import '../../core/theme/stampgo_tokens.dart';

/// Formats the `lastSyncedAt` seal as `YYYY-MM-DD HH:mm` (tabular figures
/// are applied by the caller). Only ever fed with the timestamp of a real
/// successful sync — never advanced by failed attempts (RF-014).
String formatLastSyncedAt(DateTime value) {
  String two(int part) => part.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)} '
      '${two(value.hour)}:${two(value.minute)}';
}

/// Non-blocking connectivity banner for data screens (`S02`–`S06`).
///
/// Distinguishes the three worlds by **icon + text** (never colour alone)
/// using the semantic status tokens; `OFFLINE_NO_NETWORK` (P03) and
/// `REMOTE_UNAVAILABLE` (P09) always read differently.
class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({
    super.key,
    required this.status,
    this.lastSyncedAt,
  });

  final StampGoConnectivity status;

  /// `lastSyncedAt` of the last successful sync, or null before the first.
  final DateTime? lastSyncedAt;

  (IconData, Color) _visual(StampGoSemanticColors tokens) => switch (status) {
        StampGoConnectivity.online =>
          (Icons.cloud_done_outlined, tokens.statusOnline),
        StampGoConnectivity.offlineNoNetwork =>
          (Icons.wifi_off_outlined, tokens.statusOffline),
        StampGoConnectivity.remoteUnavailable =>
          (Icons.cloud_off_outlined, tokens.statusRemoteDown),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (icon, iconColor) = _visual(tokens);
    final syncedText = lastSyncedAt == null
        ? 'Sin sincronización previa'
        : 'Última actualización: ${formatLastSyncedAt(lastSyncedAt!)}';

    return Semantics(
      liveRegion: true,
      label: '${status.bannerText}. $syncedText',
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          border: Border(
            bottom: BorderSide(color: tokens.borderControl),
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: StampGoMetrics.pagePadding,
          vertical: 10,
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: StampGoMetrics.minActionGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.bannerText,
                    style: TextStyle(
                      color: tokens.inkPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    syncedText,
                    style: TextStyle(
                      color: tokens.inkSecondary,
                      fontFeatures: const [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reactive host: renders [ConnectivityBanner] from a [ConnectivityProbe]
/// stream so screens react by themselves to network changes and to server
/// recovery (P10), with no restart and no blocking waits.
class ConnectivityBannerHost extends StatelessWidget {
  const ConnectivityBannerHost({
    super.key,
    required this.probe,
    this.lastSyncedAt,
  });

  final ConnectivityProbe probe;
  final DateTime? lastSyncedAt;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<StampGoConnectivity>(
      stream: probe.watch(),
      builder: (context, snapshot) {
        final status = snapshot.data;
        if (status == null) {
          return const SizedBox.shrink();
        }
        return ConnectivityBanner(status: status, lastSyncedAt: lastSyncedAt);
      },
    );
  }
}
