import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/auth_failure.dart';
import '../../domain/auth_session.dart';

/// `remote-api` auth endpoints (`/api/v1/auth/*`, STG-04 contracts).
abstract class RemoteAuthDataSource {
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  });

  Future<AuthSession> login({required String email, required String password});

  /// Best-effort server notification; must never throw to the caller.
  Future<void> logout(String accessToken);
}

/// Dio-backed datasource with the finite transaction timeouts (4 s/8 s).
/// Neither passwords nor tokens are ever logged (RNF10, RN-04).
class DioRemoteAuthDataSource implements RemoteAuthDataSource {
  DioRemoteAuthDataSource(this._dio);

  factory DioRemoteAuthDataSource.create(AppConfig config) =>
      DioRemoteAuthDataSource(DioClientFactory.createTransactionClient(config));

  final Dio _dio;

  AuthSession _parseSession(Response<dynamic> response) {
    final body = response.data as Map<String, dynamic>;
    final user = body['user'] as Map<String, dynamic>;
    final session = body['session'] as Map<String, dynamic>;
    return AuthSession(
      userId: user['userId'] as String,
      fullName: user['fullName'] as String,
      email: user['email'] as String,
      accessToken: session['accessToken'] as String,
      expiresAtUtc: DateTime.parse(session['expiresAt'] as String).toUtc(),
    );
  }

  AuthFailure _mapError(DioException error) {
    final status = error.response?.statusCode;
    if (status == 401) {
      return const AuthFailure(AuthFailureKind.invalidCredentials);
    }
    if (status == 409) {
      return const AuthFailure(AuthFailureKind.emailConflict);
    }
    if (status == 422) {
      final data = error.response?.data;
      final fieldErrors = <String, String>{};
      if (data is Map<String, dynamic> && data['errors'] is Map) {
        (data['errors'] as Map).forEach((field, messages) {
          if (messages is List && messages.isNotEmpty) {
            fieldErrors['$field'] = '${messages.first}';
          }
        });
      }
      return AuthFailure(AuthFailureKind.validation, fieldErrors: fieldErrors);
    }
    // No response / timeout / 5xx: the repository re-classifies it with
    // the probe (offline vs server-down) before surfacing it.
    return const AuthFailure(AuthFailureKind.remoteUnavailable);
  }

  @override
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/v1/auth/register',
        data: {'fullName': fullName, 'email': email, 'password': password},
      );
      return _parseSession(response);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/v1/auth/login',
        data: {'email': email, 'password': password},
      );
      return _parseSession(response);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> logout(String accessToken) async {
    try {
      await _dio.post<dynamic>(
        '/api/v1/auth/logout',
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
    } catch (_) {
      // Best-effort (RF-005): local cleanup proceeds regardless.
    }
  }
}
