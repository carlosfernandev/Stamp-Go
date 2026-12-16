import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/event.dart';
import '../../domain/event_failure.dart';

/// `remote-api` event endpoints (`/api/v1/events/*`, STG-05 contracts).
abstract class RemoteEventsDataSource {
  Future<List<StampGoEvent>> listEvents(String accessToken);
  Future<StampGoEvent> getEvent(String eventId, String accessToken);
  Future<StampGoEvent> createEvent(EventDraft draft, String accessToken);
  Future<StampGoEvent> updateCutoff(
    String eventId,
    DateTime newCutoffAt,
    String accessToken,
  );

  /// Returns `(entries, cutoffAt)` from the roster payload.
  Future<(List<RosterEntry>, DateTime)> downloadRoster(
    String eventId,
    String accessToken,
  );
}

/// Dio-backed datasource with finite transaction timeouts (4 s/8 s).
/// Server error envelopes map to domain failures; 403/409 explanations
/// are kept verbatim, 422 becomes per-field errors, and a dropped
/// connection surfaces as `remoteUnavailable` for the repository to
/// re-classify with the probe. No payloads are logged (RNF10).
class DioRemoteEventsDataSource implements RemoteEventsDataSource {
  DioRemoteEventsDataSource(this._dio);

  factory DioRemoteEventsDataSource.create(AppConfig config) =>
      DioRemoteEventsDataSource(
        DioClientFactory.createTransactionClient(config),
      );

  final Dio _dio;

  Options _auth(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  EventFailure _mapError(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    String? detail;
    if (data is Map<String, dynamic> && data['detail'] is String) {
      detail = data['detail'] as String;
    }
    switch (status) {
      case 403:
        return EventFailure(EventFailureKind.forbidden, message: detail);
      case 404:
        return EventFailure(EventFailureKind.notFound, message: detail);
      case 409:
        return EventFailure(EventFailureKind.conflict, message: detail);
      case 422:
        final fieldErrors = <String, String>{};
        if (data is Map<String, dynamic> && data['errors'] is Map) {
          (data['errors'] as Map).forEach((field, messages) {
            if (messages is List && messages.isNotEmpty) {
              fieldErrors['$field'] = '${messages.first}';
            }
          });
        }
        return EventFailure(
          EventFailureKind.validation,
          fieldErrors: fieldErrors,
        );
      default:
        return const EventFailure(EventFailureKind.remoteUnavailable);
    }
  }

  StampGoEvent _parseEvent(Response<dynamic> response) =>
      StampGoEvent.fromJson(response.data as Map<String, dynamic>);

  @override
  Future<List<StampGoEvent>> listEvents(String accessToken) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/v1/events',
        options: _auth(accessToken),
      );
      final list = response.data as List<dynamic>;
      return list
          .map((item) => StampGoEvent.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<StampGoEvent> getEvent(String eventId, String accessToken) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/v1/events/$eventId',
        options: _auth(accessToken),
      );
      return _parseEvent(response);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<StampGoEvent> createEvent(EventDraft draft, String accessToken) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/v1/events',
        data: draft.toCreateJson(),
        options: _auth(accessToken),
      );
      return _parseEvent(response);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<StampGoEvent> updateCutoff(
    String eventId,
    DateTime newCutoffAt,
    String accessToken,
  ) async {
    try {
      final response = await _dio.patch<dynamic>(
        '/api/v1/events/$eventId/cutoff',
        data: {'cutoffAt': newCutoffAt.toUtc().toIso8601String()},
        options: _auth(accessToken),
      );
      return _parseEvent(response);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<(List<RosterEntry>, DateTime)> downloadRoster(
    String eventId,
    String accessToken,
  ) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/v1/events/$eventId/roster',
        options: _auth(accessToken),
      );
      final body = response.data as Map<String, dynamic>;
      final entries = (body['tickets'] as List<dynamic>)
          .map((item) => RosterEntry.fromJson(item as Map<String, dynamic>))
          .toList();
      final cutoff = DateTime.parse(body['cutoffAt'] as String).toUtc();
      return (entries, cutoff);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }
}
