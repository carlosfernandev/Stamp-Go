import '../../../core/connectivity/connectivity_probe.dart';

/// Why an events operation did not complete. Writes without a healthy
/// server are refused with the real cause (RF-015); reads fall back to
/// the local snapshot instead of failing (RF-009/RF-014).
enum EventFailureKind {
  validation,
  forbidden,
  notFound,
  conflict,
  offlineNoNetwork,
  remoteUnavailable,
  unknown,
}

class EventFailure implements Exception {
  const EventFailure(
    this.kind, {
    this.fieldErrors = const {},
    this.message,
    this.connectivity,
  });

  final EventFailureKind kind;
  final Map<String, String> fieldErrors;

  /// Server-provided explanation for conflicts (already-checked-in
  /// cutoff change, roster before cutoff) — shown verbatim.
  final String? message;
  final StampGoConnectivity? connectivity;

  String get degradedMessage => switch (kind) {
    EventFailureKind.offlineNoNetwork =>
      'Sin conexión a Internet: esta operación requiere confirmación '
          'del servidor y no se aplicó ningún cambio local.',
    EventFailureKind.remoteUnavailable =>
      'Servidor no disponible: esta operación requiere confirmación '
          'del servidor y no se aplicó ningún cambio local.',
    _ => message ?? 'La operación no se pudo completar.',
  };

  @override
  String toString() => 'EventFailure($kind, $fieldErrors, $message)';
}
