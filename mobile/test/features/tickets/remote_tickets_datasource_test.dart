import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/features/tickets/data/datasources/remote_tickets_datasource.dart';
import 'package:stampgo/features/tickets/domain/ticket_failure.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.statusCode, this.body);

  final int statusCode;
  final String body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

DioRemoteTicketsDataSource _datasource(_FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://stampgo-api.ejemplo.org'));
  dio.httpClientAdapter = adapter;
  return DioRemoteTicketsDataSource(dio);
}

Map<String, dynamic> _approvedBody() => {
  'payment': {
    'paymentId': 'pay-1',
    'status': 'APPROVED',
    'basePriceCents': 2500,
    'feeAmountCents': 200,
    'totalAmountCents': 2700,
    'cardBrand': 'VISA_TEST',
    'cardLast4Test': '1111',
  },
  'ticket': {
    'ticketId': 'tkt-1',
    'eventId': 'evt-1',
    'shortCode': 'STG-ABC123',
    'status': 'ISSUED',
    'issuedAt': '2026-12-15T00:00:00Z',
    'qrPayload': {
      'v': 1,
      'eventId': 'evt-1',
      'ticketId': 'tkt-1',
      'qrToken': 'token-256bits',
    },
  },
};

void main() {
  test('purchase 201 parses payment + ticket with qr payload v1', () async {
    final adapter = _FakeAdapter(201, jsonEncode(_approvedBody()));
    final outcome = await _datasource(adapter).purchase(
      'evt-1',
      cardNumber: '4111111111111111',
      cardHolder: 'Ana Uno',
      expiry: '12/28',
      cvv: '123',
      expectedTotalCents: 2700,
      accessToken: 'jwt-token',
    );
    expect(outcome.isApproved, isTrue);
    expect(outcome.payment!.totalAmountCents, 2700);
    expect(outcome.ticket!.qrToken, 'token-256bits');
    expect(adapter.lastRequest!.path, '/api/v1/events/evt-1/tickets/purchase');
  });

  test('purchase 402 returns a declined outcome instead of throwing', () async {
    final adapter = _FakeAdapter(
      402,
      jsonEncode({
        'payment': {
          'paymentId': 'pay-2',
          'status': 'DECLINED',
          'basePriceCents': 2500,
          'feeAmountCents': 200,
          'totalAmountCents': 2700,
          'cardBrand': 'VISA_TEST',
          'cardLast4Test': '0002',
          'rejectionReason': 'INSUFFICIENT_FUNDS_SIMULATED',
        },
      }),
    );
    final outcome = await _datasource(adapter).purchase(
      'evt-1',
      cardNumber: '4000000000000002',
      cardHolder: 'Ana Uno',
      expiry: '12/28',
      cvv: '123',
      expectedTotalCents: 2700,
      accessToken: 'jwt-token',
    );
    expect(outcome.isApproved, isFalse);
    expect(outcome.payment!.status, 'DECLINED');
    expect(outcome.declinedMessage, contains('fondos insuficientes'));
  });

  test('422 expected-total mismatch maps to its field', () async {
    final adapter = _FakeAdapter(
      422,
      jsonEncode({
        'code': 'VALIDATION_ERROR',
        'errors': {
          'expectedTotalCents': ['El total esperado no coincide'],
        },
      }),
    );
    await expectLater(
      _datasource(adapter).purchase(
        'evt-1',
        cardNumber: '4111111111111111',
        cardHolder: 'Ana Uno',
        expiry: '12/28',
        cvv: '123',
        expectedTotalCents: 2500,
        accessToken: 'jwt-token',
      ),
      throwsA(
        isA<TicketFailure>().having(
          (f) => f.fieldErrors['expectedTotalCents'],
          'expectedTotalCents',
          contains('no coincide'),
        ),
      ),
    );
  });

  test('free issuance parses the ticket payload', () async {
    final adapter = _FakeAdapter(
      201,
      jsonEncode({'ticket': _approvedBody()['ticket']}),
    );
    final outcome = await _datasource(adapter).issueFree('evt-1', 'jwt-token');
    expect(outcome.ticket!.ticketId, 'tkt-1');
    expect(adapter.lastRequest!.path, '/api/v1/events/evt-1/tickets/free');
  });
}
