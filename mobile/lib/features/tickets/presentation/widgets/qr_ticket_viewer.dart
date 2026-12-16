import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/stampgo_tokens.dart';
import '../../domain/ticket.dart';

/// Offline QR viewer for one confirmed ticket (RF-012, RN-19).
///
/// The QR encodes the canonical `v:1` payload and always renders on the
/// `surfaceQrSafe` light canvas with a quiet zone of at least 4 modules
/// (padding), even under a dark system theme — optical contrast at the
/// gate is never sacrificed. The short code and ticket status stay
/// visible beside it as human-readable fallback.
class QrTicketViewer extends StatelessWidget {
  const QrTicketViewer({super.key, required this.ticket});

  final StoredTicket ticket;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      label:
          'Código QR del ticket ${ticket.shortCode}, estado ${ticket.status}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const Key('qrCanvas'),
            color: tokens.surfaceQrSafe,
            padding: const EdgeInsets.all(24),
            child: QrImageView(
              data: ticket.qrPayloadString,
              version: QrVersions.auto,
              size: 220,
              backgroundColor: tokens.surfaceQrSafe,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            ticket.shortCode,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tokens.inkPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFeatures: const [ui.FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Estado: ${ticket.status}',
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens.inkSecondary),
          ),
          if (ticket.checkedInAt != null)
            Text(
              'Ingresó: ${ticket.checkedInAt!.toLocal()}',
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.inkSecondary),
            ),
        ],
      ),
    );
  }
}
