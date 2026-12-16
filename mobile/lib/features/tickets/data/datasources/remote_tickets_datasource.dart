import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/ticket.dart';
import '../../domain/ticket_failure.dart';

/// `remote-api` ticket endpoints (STG-06 contracts).
abstract class RemoteTicketsDataSource {
  Future<PurchaseOutcome> issueFree(String eventId, String accessToken);

  Future<PurchaseOutcome> purchase(
    String eventId, {
    required String cardNumber,
    required String cardHolder,
    required String expiry,
    required String cvv,
    required int expectedTotalCents,
    required String accessToken,
  });

  /// `GET /tickets/me`: confirmed tickets of the authenticated user.
  Future<List<StoredTicket>> fetchMyTickets(
    String accessToken, {
    required String userId,
  });
}

/// Dio-backed datasource (timeouts 4 s/8 s). A 402 declines the payment:
/// it is returned as a declined outcome, never thrown and never turned
/// into a ticket. 409/404 keep the server message; 422 maps per field.
/// Card data travels only to the evaluation endpoint and is never
/// logged or persisted by this layer (RN-17).
class DioRemoteTicketsDataSource implements RemoteTicketsDataSource {
  DioRemoteTicketsDataSource(this._dio);

  factory DioRemoteTicketsDataSource.create(AppConfig config) =>
      DioRemoteTicketsDataSource(
        DioClientFactory.createTransactionClient(config),
      );

  final Dio _dio;

  Options _auth(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  TicketFailure _mapError(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    String? detail;
    if (data is Map<String, dynamic> && data['detail'] is String) {
      detail = data['detail'] as String;
    }
    switch (status) {
      case 404:
        return TicketFailure(TicketFailureKind.notFound, message: detail);
      case 409:
        return TicketFailure(TicketFailureKind.conflict, message: detail);
      case 422:
        final fieldErrors = <String, String>{};
        if (data is Map<String, dynamic> && data['errors'] is Map) {
          (data['errors'] as Map).forEach((field, messages) {
            if (messages is List && messages.isNotEmpty) {
              fieldErrors['$field'] = '${messages.first}';
            }
          });
        }
        return TicketFailure(
          TicketFailureKind.validation,
          fieldErrors: fieldErrors,
        );
      default:
        return const TicketFailure(TicketFailureKind.remoteUnavailable);
    }
  }

  PurchaseOutcome _parseOutcome(
    Response<dynamic> response, {
    bool free = false,
  }) {
    final body = response.data as Map<String, dynamic>;
    final paymentJson = body['payment'];
    return PurchaseOutcome(
      payment: paymentJson == null
          ? null
          : TicketPayment.fromJson(paymentJson as Map<String, dynamic>),
      ticket: IssuedTicket.fromJson(body['ticket'] as Map<String, dynamic>),
    );
  }

  @override
  Future<List<StoredTicket>> fetchMyTickets(
    String accessToken, {
    required String userId,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/v1/tickets/me',
        options: _auth(accessToken),
      );
      final list = response.data as List<dynamic>;
      return list.map((item) {
        final json = item as Map<String, dynamic>;
        final payload = json['qrPayload'] as Map<String, dynamic>?;
        // Canonical key order (v,eventId,ticketId,qrToken) for S06.
        final payloadJson = jsonEncode({
          'v': payload?['v'] ?? 1,
          'eventId': payload?['eventId'] ?? json['eventId'],
          'ticketId': payload?['ticketId'] ?? json['ticketId'],
          'qrToken': payload?['qrToken'] ?? json['qrToken'],
        });
        return StoredTicket.fromMeJson(
          json,
          userId: userId,
          qrPayloadJson: payloadJson,
        );
      }).toList();
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<PurchaseOutcome> issueFree(String eventId, String accessToken) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/v1/events/$eventId/tickets/free',
        options: _auth(accessToken),
      );
      return _parseOutcome(response, free: true);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<PurchaseOutcome> purchase(
    String eventId, {
    required String cardNumber,
    required String cardHolder,
    required String expiry,
    required String cvv,
    required int expectedTotalCents,
    required String accessToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/v1/events/$eventId/tickets/purchase',
        data: {
          'testCardNumber': cardNumber,
          'testCardHolder': cardHolder,
          'testExpiry': expiry,
          'testCvv': cvv,
          'expectedTotalCents': expectedTotalCents,
        },
        options: _auth(accessToken),
      );
      return _parseOutcome(response);
    } on DioException catch (error) {
      if (error.response?.statusCode == 402) {
        final data = error.response?.data;
        if (data is Map<String, dynamic> && data['payment'] is Map) {
          return PurchaseOutcome(
            payment: TicketPayment.fromJson(
              data['payment'] as Map<String, dynamic>,
            ),
            ticket: null,
          );
        }
      }
      throw _mapError(error);
    }
  }
}
