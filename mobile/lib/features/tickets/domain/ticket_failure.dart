import '../../../core/connectivity/connectivity_probe.dart';

/// Why an issuance attempt did not complete. Offline/server-down are
/// controlled degradations (RF-015): no ticket is ever confirmed
/// locally without a server 201.
enum TicketFailureKind {
  validation,
  conflict,
  notFound,
  offlineNoNetwork,
  remoteUnavailable,
  unknown,
}

class TicketFailure implements Exception {
  const TicketFailure(
    this.kind, {
    this.fieldErrors = const {},
    this.message,
    this.connectivity,
  });

  final TicketFailureKind kind;
  final Map<String, String> fieldErrors;
  final String? message;
  final StampGoConnectivity? connectivity;

  String get degradedMessage => switch (kind) {
    TicketFailureKind.offlineNoNetwork =>
      'Sin conexión a Internet: la emisión requiere confirmación del '
          'servidor. No se creó ningún ticket.',
    TicketFailureKind.remoteUnavailable =>
      'Servidor no disponible: la emisión requiere confirmación del '
          'servidor. No se creó ningún ticket.',
    _ => message ?? 'La emisión no se pudo completar.',
  };

  @override
  String toString() => 'TicketFailure($kind, $fieldErrors, $message)';
}
