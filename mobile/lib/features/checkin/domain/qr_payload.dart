import 'dart:convert';

/// Parsed QR payload (`v: 1` contract, SAD/03 §3.3 Ejemplo 1).
class QrPayload {
  const QrPayload({
    required this.eventId,
    required this.ticketId,
    required this.qrToken,
  });

  final String eventId;
  final String ticketId;
  final String qrToken;
}

enum QrParseError {
  tooLong,
  notJson,
  wrongVersion,
  missingField,
  badTokenFormat,
}

/// Defensive parsing of a scanned string (untrusted input, RNF02):
/// length cap, JSON object, `v == 1`, string id/token fields and a
/// minimum-entropy token shape — all checked **before** any storage
/// access, so alien/malicious QRs never reach the local store.
({QrPayload? payload, QrParseError? error}) parseQrPayload(String raw) {
  final text = raw.trim();
  if (text.length > 512) {
    return (payload: null, error: QrParseError.tooLong);
  }
  Object? decoded;
  try {
    decoded = jsonDecode(text);
  } catch (_) {
    return (payload: null, error: QrParseError.notJson);
  }
  if (decoded is! Map<String, dynamic>) {
    return (payload: null, error: QrParseError.notJson);
  }
  if (decoded['v'] != 1) {
    return (payload: null, error: QrParseError.wrongVersion);
  }
  final eventId = decoded['eventId'];
  final ticketId = decoded['ticketId'];
  final qrToken = decoded['qrToken'];
  if (eventId is! String ||
      eventId.isEmpty ||
      ticketId is! String ||
      ticketId.isEmpty ||
      qrToken is! String ||
      qrToken.isEmpty) {
    return (payload: null, error: QrParseError.missingField);
  }
  // CSPRNG 256-bit tokens are 43-char base64url; require at least the
  // catalog floor (≥22 chars) and a sane charset before any lookup.
  if (qrToken.length < 22 || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(qrToken)) {
    return (payload: null, error: QrParseError.badTokenFormat);
  }
  return (
    payload: QrPayload(eventId: eventId, ticketId: ticketId, qrToken: qrToken),
    error: null,
  );
}

String qrParseErrorMessage(QrParseError error) => switch (error) {
  QrParseError.tooLong => 'Código ilegible (demasiado largo).',
  QrParseError.notJson => 'Código ilegible: no es un QR de StampGo.',
  QrParseError.wrongVersion => 'Versión de QR no soportada.',
  QrParseError.missingField => 'QR incompleto: faltan datos del ticket.',
  QrParseError.badTokenFormat => 'QR con token inválido.',
};
