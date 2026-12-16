import '../../../core/connectivity/connectivity_probe.dart';

/// Why an auth operation did not complete. [validation] carries
/// per-field messages (mapped from the server 422 envelope or from the
/// local preventive validator); [offlineNoNetwork] /
/// [remoteUnavailable] are the controlled-degradation causes (RF-015)
/// and always distinguish "no network" from "server down" (P03 vs P09).
enum AuthFailureKind {
  validation,
  invalidCredentials,
  emailConflict,
  offlineNoNetwork,
  remoteUnavailable,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(
    this.kind, {
    this.fieldErrors = const {},
    this.connectivity,
  });

  final AuthFailureKind kind;
  final Map<String, String> fieldErrors;
  final StampGoConnectivity? connectivity;

  /// Copy shown when the degraded (offline/server-down) path blocked the
  /// operation: an initial auth can never be confirmed locally.
  String get degradedMessage => switch (kind) {
    AuthFailureKind.offlineNoNetwork =>
      'Sin conexión a Internet: el acceso requiere confirmación del '
          'servidor. No se creó ninguna sesión local.',
    AuthFailureKind.remoteUnavailable =>
      'Servidor no disponible: el acceso requiere confirmación del '
          'servidor. No se creó ninguna sesión local.',
    _ => 'No se pudo completar el acceso.',
  };

  @override
  String toString() => 'AuthFailure($kind, $fieldErrors)';
}
