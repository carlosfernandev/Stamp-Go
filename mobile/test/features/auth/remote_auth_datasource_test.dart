import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/features/auth/data/datasources/remote_auth_datasource.dart';
import 'package:stampgo/features/auth/domain/auth_failure.dart';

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

DioRemoteAuthDataSource _datasource(_FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://stampgo-api.ejemplo.org'));
  dio.httpClientAdapter = adapter;
  return DioRemoteAuthDataSource(dio);
}

void main() {
  test('register parses the 201 profile+session payload', () async {
    final adapter = _FakeAdapter(
      201,
      jsonEncode({
        'user': {
          'userId': 'usr-1',
          'fullName': 'Ana Uno',
          'email': 'ana@example.org',
        },
        'session': {
          'accessToken': 'jwt-token',
          'tokenType': 'Bearer',
          'expiresAt': '2026-12-18T00:00:00Z',
        },
      }),
    );
    final session = await _datasource(adapter).register(
      fullName: 'Ana Uno',
      email: 'ana@example.org',
      password: 'stampgo123',
    );

    expect(session.userId, 'usr-1');
    expect(session.accessToken, 'jwt-token');
    expect(session.expiresAtUtc, DateTime.utc(2026, 12, 18));
    expect(adapter.lastRequest!.path, '/api/v1/auth/register');
    expect((adapter.lastRequest!.data as Map)['email'], 'ana@example.org');
  });

  test('409 duplicate email maps to emailConflict', () async {
    final adapter = _FakeAdapter(409, jsonEncode({'detail': 'duplicado'}));
    await expectLater(
      _datasource(adapter).register(
        fullName: 'Ana Uno',
        email: 'ana@example.org',
        password: 'stampgo123',
      ),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.kind,
          'kind',
          AuthFailureKind.emailConflict,
        ),
      ),
    );
  });

  test('422 envelope maps to per-field validation errors', () async {
    final adapter = _FakeAdapter(
      422,
      jsonEncode({
        'code': 'VALIDATION_ERROR',
        'message': 'Uno o más campos no cumplen las reglas del contrato.',
        'errors': {
          'email': ['El correo electrónico no tiene un formato válido.'],
          'password': ['String should have at least 8 characters'],
        },
      }),
    );
    await expectLater(
      _datasource(adapter).login(email: 'bad', password: 'short'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.fieldErrors['email'],
          'email error',
          contains('formato válido'),
        ),
      ),
    );
  });

  test('401 maps to invalidCredentials; logout never throws', () async {
    final unauthorized = _FakeAdapter(
      401,
      '{"detail":"Credenciales inválidas"}',
    );
    await expectLater(
      _datasource(
        unauthorized,
      ).login(email: 'ana@example.org', password: 'wrong-pass'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.kind,
          'kind',
          AuthFailureKind.invalidCredentials,
        ),
      ),
    );

    final failing = _FakeAdapter(500, 'boom');
    await _datasource(failing).logout('jwt-token'); // must not throw
    expect(failing.lastRequest!.path, '/api/v1/auth/logout');
  });
}
