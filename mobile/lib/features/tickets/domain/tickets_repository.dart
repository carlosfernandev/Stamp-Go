import 'ticket.dart';

/// Ticket issuance use cases (domain contract). Every issuance is
/// server-authoritative: a ticket exists locally only after a server
/// 201, and is persisted immediately so S05 can show it offline.
abstract class TicketsRepository {
  /// Free direct issuance on an open FREE event (RF-010).
  Future<PurchaseOutcome> issueFreeTicket({
    required String eventId,
    required String eventTitle,
    required String eventLocation,
    required String eventStartsAtIso,
  });

  /// Simulated purchase on an open PAID event (RF-011/D02). The server
  /// computes the total; [expectedTotalCents] is the client's preview
  /// of the same integer arithmetic and must match it.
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
  });

  /// Confirmed tickets of the signed-in user read **from disk only**
  /// (no network call): the S05 list works in airplane mode and after
  /// a cold restart (RF-012, P04/P05). Never includes another user's
  /// tickets (D03).
  Future<List<StoredTicket>> myTickets();

  /// Online refresh from `GET /tickets/me`; persists the fresh snapshot
  /// atomically. Refused with the real cause when there is no healthy
  /// server (the local list remains untouched).
  Future<List<StoredTicket>> refreshMyTickets();

  /// `lastSyncedAt` of the local tickets snapshot, if ever synced.
  Future<DateTime?> lastSyncedAt();
}
