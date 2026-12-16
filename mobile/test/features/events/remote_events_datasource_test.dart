import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/features/events/data/datasources/remote_events_datasource.dart';
import 'package:stampgo/features/events/domain/event.dart';
import 'package:stampgo/features/events/domain/event_failure.dart';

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

DioRemoteEventsDataSource _datasource(_FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://stampgo-api.ejemplo.org'));
  dio.httpClientAdapter = adapter;
  return DioRemoteEventsDataSource(dio);
}

Map<String, dynamic> _eventJson() => {
  'id': 'evt-1',
  'creatorId': 'usr-1',
  'title': 'Festival Indie',
  'description': 'Concierto',
  'location': 'Quito',
  'modality': 'PAID',
  'basePriceCents': 2500,
  'feeAmountCents': 200,
  'totalAmountCents': 2700,
  'capacity': 50,
  'issuedCount': 3,
  'remainingCapacity': 47,
  'startsAt': '2026-12-20T20:00:00Z',
  'originalCutoffAt': '2026-12-19T20:00:00Z',
  'cutoffAt': '2026-12-19T20:00:00Z',
  'status': 'OPEN',
  'createdAt': '2026-12-15T00:00:00Z',
  'updatedAt': '2026-12-15T00:00:00Z',
};

void main() {
  test('listEvents parses the catalog and sends the bearer token', () async {
    final adapter = _FakeAdapter(200, jsonEncode([_eventJson()]));
    final events = await _datasource(adapter).listEvents('jwt-token');
    expect(events.single.title, 'Festival Indie');
    expect(events.single.feeAmountCents, 200);
    expect(adapter.lastRequest!.headers['Authorization'], 'Bearer jwt-token');
  });

  test('roster payload parses entries and cutoff', () async {
    final adapter = _FakeAdapter(
      200,
      jsonEncode({
        'eventId': 'evt-1',
        'status': 'CUTOFF_CLOSED',
        'cutoffAt': '2026-12-19T20:00:00Z',
        'total': 1,
        'tickets': [
          {
            'ticketId': 'tkt-1',
            'attendeeId': 'usr-2',
            'attendeeName': 'Ana Uno',
            'attendeeEmail': 'ana@example.org',
            'qrToken': 'TOKEN-A',
            'shortCode': 'STG-AAAAAA',
            'status': 'ISSUED',
            'issuedAt': '2026-12-15T00:00:00Z',
            'checkedInAt': null,
          },
        ],
      }),
    );
    final (entries, cutoff) = await _datasource(
      adapter,
    ).downloadRoster('evt-1', 'jwt-token');
    expect(entries.single.qrToken, 'TOKEN-A');
    expect(cutoff, DateTime.utc(2026, 12, 19, 20));
  });

  test('422 cutoff envelope maps to the cutoffAt field', () async {
    final adapter = _FakeAdapter(
      422,
      jsonEncode({
        'code': 'VALIDATION_ERROR',
        'errors': {
          'cutoffAt': [
            'La fecha de corte no puede desplazarse más de 24 horas respecto a la fecha original.',
          ],
        },
      }),
    );
    await expectLater(
      _datasource(
        adapter,
      ).updateCutoff('evt-1', DateTime.utc(2026, 12, 25), 'jwt-token'),
      throwsA(
        isA<EventFailure>().having(
          (f) => f.fieldErrors['cutoffAt'],
          'cutoffAt',
          contains('24 horas'),
        ),
      ),
    );
  });

  test('403 roster maps to forbidden with the server message', () async {
    final adapter = _FakeAdapter(
      403,
      jsonEncode({
        'detail': 'Solo el organizador creador puede realizar esta operación',
      }),
    );
    await expectLater(
      _datasource(adapter).downloadRoster('evt-1', 'jwt-token'),
      throwsA(
        isA<EventFailure>().having(
          (f) => f.kind,
          'kind',
          EventFailureKind.forbidden,
        ),
      ),
    );
  });

  test('EventDraft toCreateJson carries integer cents and ISO dates', () {
    final draft = EventDraft(
      title: 'Festival Indie',
      description: '',
      location: 'Quito',
      modality: 'PAID',
      basePriceCents: 2500,
      capacity: 50,
      startsAt: DateTime.utc(2026, 12, 20, 20),
      cutoffAt: DateTime.utc(2026, 12, 19, 20),
    );
    final json = draft.toCreateJson();
    expect(json['basePriceCents'], 2500);
    expect(json['startsAt'], '2026-12-20T20:00:00.000Z');
  });
}
