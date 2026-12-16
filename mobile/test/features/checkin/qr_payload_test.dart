import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/features/checkin/domain/qr_payload.dart';

String _payload({
  int v = 1,
  String eventId = 'evt-1',
  String ticketId = 'tkt-1',
  String qrToken = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
}) => jsonEncode({
  'v': v,
  'eventId': eventId,
  'ticketId': ticketId,
  'qrToken': qrToken,
});

void main() {
  group('parseQrPayload (untrusted input gate)', () {
    test('valid v1 payload parses', () {
      final result = parseQrPayload(_payload());
      expect(result.error, isNull);
      expect(result.payload!.ticketId, 'tkt-1');
      expect(result.payload!.qrToken.length, greaterThanOrEqualTo(22));
    });

    test('non-JSON and oversized codes are rejected before any lookup', () {
      expect(parseQrPayload('esto no es json').error, QrParseError.notJson);
      expect(parseQrPayload('x' * 600).error, QrParseError.tooLong);
      expect(parseQrPayload('12345').error, QrParseError.notJson);
    });

    test('wrong version and missing fields are rejected', () {
      expect(parseQrPayload(_payload(v: 2)).error, QrParseError.wrongVersion);
      final missing = jsonEncode({'v': 1, 'eventId': 'evt-1'});
      expect(parseQrPayload(missing).error, QrParseError.missingField);
    });

    test('short or malformed tokens are rejected', () {
      expect(
        parseQrPayload(_payload(qrToken: 'corto')).error,
        QrParseError.badTokenFormat,
      );
      expect(
        parseQrPayload(_payload(qrToken: 'con espacios y símbolos!!##')).error,
        QrParseError.badTokenFormat,
      );
    });
  });
}
