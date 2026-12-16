import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/checkin_repository.dart';

class RemoteSyncResult {
  const RemoteSyncResult({
    required this.appliedOperationIds,
    required this.alreadyProcessedOperationIds,
    required this.rejectedReasons,
  });

  final List<String> appliedOperationIds;
  final List<String> alreadyProcessedOperationIds;

  /// operationId → server rejection reason code.
  final Map<String, String> rejectedReasons;
}

class RemoteCheckinException implements Exception {
  const RemoteCheckinException(this.message);
  final String message;
}

/// `remote-api` check-in sync endpoint (STG-07 contract).
abstract class RemoteCheckinDataSource {
  Future<RemoteSyncResult> sync(
    String eventId,
    String accessToken,
    List<CheckinSyncRecord> records,
  );
}

/// Dio-backed datasource (timeouts 4 s/8 s). QR tokens are sent only
/// inside the sync payload and never logged (RNF10).
class DioRemoteCheckinDataSource implements RemoteCheckinDataSource {
  DioRemoteCheckinDataSource(this._dio);

  factory DioRemoteCheckinDataSource.create(AppConfig config) =>
      DioRemoteCheckinDataSource(
        DioClientFactory.createTransactionClient(config),
      );

  final Dio _dio;

  @override
  Future<RemoteSyncResult> sync(
    String eventId,
    String accessToken,
    List<CheckinSyncRecord> records,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/v1/events/$eventId/checkins/sync',
        data: {
          'clientSyncedAttemptAt': DateTime.now().toUtc().toIso8601String(),
          'records': [
            for (final record in records)
              {
                'operationId': record.operationId,
                'ticketId': record.ticketId,
                'qrToken': record.qrToken,
                'checkedInAt': record.checkedInAt.toIso8601String(),
              },
          ],
        },
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
      final body = response.data as Map<String, dynamic>;
      final rejected = <String, String>{};
      for (final item in (body['rejectedRecords'] as List<dynamic>? ?? [])) {
        final entry = item as Map<String, dynamic>;
        rejected['${entry['operationId']}'] =
            '${entry['reason'] ?? 'REJECTED'}';
      }
      return RemoteSyncResult(
        appliedOperationIds: [
          for (final id
              in (body['appliedOperationIds'] as List<dynamic>? ?? []))
            '$id',
        ],
        alreadyProcessedOperationIds: [
          for (final id
              in (body['alreadyProcessedOperationIds'] as List<dynamic>? ?? []))
            '$id',
        ],
        rejectedReasons: rejected,
      );
    } on DioException catch (error) {
      final detail = (error.response?.data is Map<String, dynamic>)
          ? (error.response!.data as Map<String, dynamic>)['detail']
          : null;
      throw RemoteCheckinException(
        detail is String
            ? detail
            : 'El servidor no confirmó la sincronización.',
      );
    }
  }
}
