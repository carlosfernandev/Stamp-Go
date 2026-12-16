import 'dart:convert';

import '../../../../core/config/app_config.dart';
import '../../../../core/connectivity/connectivity_probe.dart';
import '../../../../core/storage/local_database.dart';
import '../../../../core/storage/local_store.dart';
import '../../../../core/storage/secure_session_store.dart';
import '../../domain/test_card.dart';
import '../../domain/ticket.dart';
import '../../domain/ticket_failure.dart';
import '../../domain/tickets_repository.dart';
import '../datasources/remote_tickets_datasource.dart';

/// Coordinates probe + remote issuance + immediate local persistence.
///
/// Issuance is server-authoritative (RF-015): without a healthy server
/// the attempt is refused with the real cause and **nothing is stored
/// as a confirmed ticket**. Only a server 201 persists a `my_tickets`
/// row (`CONFIRMED_SERVER`), so S05 can show the QR offline at once.
class TicketsRepositoryImpl implements TicketsRepository {
  TicketsRepositoryImpl({
    required this.remote,
    required this.probe,
    required this.localStore,
    required this.secureSessionStore,
  });

  factory TicketsRepositoryImpl.create(AppConfig config) {
    return TicketsRepositoryImpl(
      remote: DioRemoteTicketsDataSource.create(config),
      probe: ConnectivityProbe(config: config),
      localStore: LocalStore(LocalDatabase()),
      secureSessionStore: SecureSessionStore(),
    );
  }

  final RemoteTicketsDataSource remote;
  final ConnectivityProbe probe;
  final LocalStore localStore;
  final SecureSessionStore secureSessionStore;

  Future<StampGoConnectivity> _safeCheck() async {
    try {
      return await probe.check();
    } catch (_) {
      return StampGoConnectivity.offlineNoNetwork;
    }
  }

  Future<void> _requireHealthyServer() async {
    final state = await _safeCheck();
    if (state == StampGoConnectivity.offlineNoNetwork) {
      throw TicketFailure(
        TicketFailureKind.offlineNoNetwork,
        connectivity: state,
      );
    }
    if (state == StampGoConnectivity.remoteUnavailable) {
      throw TicketFailure(
        TicketFailureKind.remoteUnavailable,
        connectivity: state,
      );
    }
  }

  Future<String> _accessToken() async {
    final session = await secureSessionStore.readSession();
    if (session == null) {
      throw const TicketFailure(TicketFailureKind.conflict);
    }
    return session.accessToken;
  }

  Future<PurchaseOutcome> _persistIfApproved(
    PurchaseOutcome outcome, {
    required String eventId,
    required String eventTitle,
    required String eventLocation,
    required String eventStartsAtIso,
  }) async {
    final ticket = outcome.ticket;
    if (ticket == null) return outcome; // declined: nothing is stored
    final session = await secureSessionStore.readSession();
    await localStore.saveMyTickets(
      tickets: [
        {
          'ticket_id': ticket.ticketId,
          'user_id': session?.userId,
          'event_id': eventId,
          'event_title': eventTitle,
          'event_location': eventLocation,
          'event_starts_at': eventStartsAtIso,
          'qr_token': ticket.qrToken,
          'qr_payload_json': jsonEncode(ticket.qrPayload),
          'short_code': ticket.shortCode,
          'status': ticket.status,
          'total_paid_cents': outcome.payment?.totalAmountCents ?? 0,
          'issued_at': ticket.issuedAt.toIso8601String(),
          'checked_in_at': null,
          'sync_origin': 'CONFIRMED_SERVER',
        },
      ],
      syncedAtUtc: DateTime.now().toUtc().toIso8601String(),
    );
    return outcome;
  }

  Future<T> _remoteOrDegraded<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on TicketFailure catch (failure) {
      if (failure.kind == TicketFailureKind.remoteUnavailable) {
        final state = await _safeCheck();
        throw TicketFailure(failure.kind, connectivity: state);
      }
      rethrow;
    }
  }

  @override
  Future<PurchaseOutcome> issueFreeTicket({
    required String eventId,
    required String eventTitle,
    required String eventLocation,
    required String eventStartsAtIso,
  }) async {
    await _requireHealthyServer();
    final token = await _accessToken();
    final outcome = await _remoteOrDegraded(
      () => remote.issueFree(eventId, token),
    );
    return _persistIfApproved(
      outcome,
      eventId: eventId,
      eventTitle: eventTitle,
      eventLocation: eventLocation,
      eventStartsAtIso: eventStartsAtIso,
    );
  }

  @override
  Future<PurchaseOutcome> purchaseTicket({
    required String eventId,
    required String eventTitle,
    required String eventLocation,
    required String eventStartsAtIso,
    required String cardNumber,
    required String cardHolder,
    required String expiry,
    required String cvv,
    required int expectedTotalCents,
  }) async {
    final errors = TestCardValidator.validate(
      cardNumber: cardNumber,
      holder: cardHolder,
      expiry: expiry,
      cvv: cvv,
    );
    if (errors.isNotEmpty) {
      throw TicketFailure(TicketFailureKind.validation, fieldErrors: errors);
    }
    await _requireHealthyServer();
    final token = await _accessToken();
    final outcome = await _remoteOrDegraded(
      () => remote.purchase(
        eventId,
        cardNumber: cardNumber.replaceAll(' ', '').replaceAll('-', ''),
        cardHolder: cardHolder.trim(),
        expiry: expiry.trim(),
        cvv: cvv.trim(),
        expectedTotalCents: expectedTotalCents,
        accessToken: token,
      ),
    );
    return _persistIfApproved(
      outcome,
      eventId: eventId,
      eventTitle: eventTitle,
      eventLocation: eventLocation,
      eventStartsAtIso: eventStartsAtIso,
    );
  }

  @override
  Future<List<StoredTicket>> myTickets() async {
    final session = await secureSessionStore.readSession();
    if (session == null) return const [];
    final rows = await localStore.getMyTickets();
    // Disk-only read (RF-012): filtered to the signed-in user so a
    // previous user's QR is never visible after a switch (D03).
    return rows
        .map(StoredTicket.fromRow)
        .where((ticket) => ticket.userId == session.userId)
        .toList();
  }

  @override
  Future<List<StoredTicket>> refreshMyTickets() async {
    await _requireHealthyServer();
    final session = await secureSessionStore.readSession();
    if (session == null) {
      throw const TicketFailure(TicketFailureKind.conflict);
    }
    final fresh = await _remoteOrDegraded(
      () => remote.fetchMyTickets(session.accessToken, userId: session.userId),
    );
    await localStore.replaceMyTickets(
      tickets: [for (final ticket in fresh) ticket.toRow()],
      syncedAtUtc: DateTime.now().toUtc().toIso8601String(),
    );
    return fresh;
  }

  @override
  Future<DateTime?> lastSyncedAt() async {
    final raw = await localStore.lastSyncedAt(LocalStore.myTicketsResource);
    return raw == null ? null : DateTime.parse(raw).toUtc();
  }
}
