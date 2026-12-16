/// Issued ticket as returned inside the server purchase/free payload
/// (SAD/03 Ejemplo 1), including the offline QR payload `v: 1`.
class IssuedTicket {
  const IssuedTicket({
    required this.ticketId,
    required this.eventId,
    required this.shortCode,
    required this.status,
    required this.issuedAt,
    required this.qrToken,
  });

  final String ticketId;
  final String eventId;
  final String shortCode;
  final String status;
  final DateTime issuedAt;
  final String qrToken;

  Map<String, Object?> get qrPayload => {
    'v': 1,
    'eventId': eventId,
    'ticketId': ticketId,
    'qrToken': qrToken,
  };

  factory IssuedTicket.fromJson(Map<String, dynamic> json) {
    final payload = json['qrPayload'] as Map<String, dynamic>;
    return IssuedTicket(
      ticketId: json['ticketId'] as String,
      eventId: json['eventId'] as String,
      shortCode: (json['shortCode'] ?? '') as String,
      status: (json['status'] ?? 'ISSUED') as String,
      issuedAt: DateTime.parse(json['issuedAt'] as String).toUtc(),
      qrToken: payload['qrToken'] as String,
    );
  }
}

/// Symbolic payment record (base/fee/total in integer cents, RN-16).
/// Never carries a full card number or CVV (RN-17).
class TicketPayment {
  const TicketPayment({
    required this.paymentId,
    required this.status,
    required this.basePriceCents,
    required this.feeAmountCents,
    required this.totalAmountCents,
    required this.cardBrand,
    required this.cardLast4Test,
    this.rejectionReason,
  });

  final String paymentId;

  /// `APPROVED` or `DECLINED`.
  final String status;
  final int basePriceCents;
  final int feeAmountCents;
  final int totalAmountCents;
  final String cardBrand;
  final String cardLast4Test;
  final String? rejectionReason;

  bool get isApproved => status == 'APPROVED';

  factory TicketPayment.fromJson(Map<String, dynamic> json) => TicketPayment(
    paymentId: json['paymentId'] as String,
    status: json['status'] as String,
    basePriceCents: (json['basePriceCents'] as num).toInt(),
    feeAmountCents: (json['feeAmountCents'] as num).toInt(),
    totalAmountCents: (json['totalAmountCents'] as num).toInt(),
    cardBrand: (json['cardBrand'] ?? '') as String,
    cardLast4Test: (json['cardLast4Test'] ?? '') as String,
    rejectionReason: json['rejectionReason'] as String?,
  );
}

/// A confirmed ticket as persisted locally (`my_tickets`, SAD/03 §3.2)
/// and served by `GET /tickets/me`. This is what S05 renders offline.
class StoredTicket {
  const StoredTicket({
    required this.ticketId,
    required this.userId,
    required this.eventId,
    required this.eventTitle,
    required this.eventLocation,
    required this.eventStartsAt,
    required this.qrToken,
    required this.qrPayloadJson,
    required this.shortCode,
    required this.status,
    required this.totalPaidCents,
    required this.issuedAt,
    required this.checkedInAt,
    required this.syncOrigin,
  });

  final String ticketId;
  final String userId;
  final String eventId;
  final String eventTitle;
  final String eventLocation;
  final DateTime? eventStartsAt;
  final String qrToken;
  final String qrPayloadJson;
  final String shortCode;
  final String status;
  final int totalPaidCents;
  final DateTime? issuedAt;
  final DateTime? checkedInAt;
  final String syncOrigin;

  /// Canonical QR payload string (`v:1` contract): same JSON the
  /// scanner in S06 parses — event, ticket and opaque secret.
  String get qrPayloadString {
    // Stored payloads were encoded by this app in canonical key order;
    // fall back to rebuilding it from the columns when needed.
    if (qrPayloadJson.isNotEmpty) return qrPayloadJson;
    return '{"v":1,"eventId":"$eventId","ticketId":"$ticketId",'
        '"qrToken":"$qrToken"}';
  }

  factory StoredTicket.fromRow(Map<String, Object?> row) => StoredTicket(
    ticketId: row['ticket_id'] as String,
    userId: (row['user_id'] ?? '') as String,
    eventId: (row['event_id'] ?? '') as String,
    eventTitle: (row['event_title'] ?? '') as String,
    eventLocation: (row['event_location'] ?? '') as String,
    eventStartsAt: row['event_starts_at'] == null
        ? null
        : DateTime.parse(row['event_starts_at'] as String).toUtc(),
    qrToken: (row['qr_token'] ?? '') as String,
    qrPayloadJson: (row['qr_payload_json'] ?? '') as String,
    shortCode: (row['short_code'] ?? '') as String,
    status: (row['status'] ?? 'ISSUED') as String,
    totalPaidCents: (row['total_paid_cents'] as num?)?.toInt() ?? 0,
    issuedAt: row['issued_at'] == null
        ? null
        : DateTime.parse(row['issued_at'] as String).toUtc(),
    checkedInAt: row['checked_in_at'] == null
        ? null
        : DateTime.parse(row['checked_in_at'] as String).toUtc(),
    syncOrigin: (row['sync_origin'] ?? 'CONFIRMED_SERVER') as String,
  );

  factory StoredTicket.fromMeJson(
    Map<String, dynamic> json, {
    required String userId,
    required String qrPayloadJson,
  }) => StoredTicket(
    ticketId: json['ticketId'] as String,
    userId: userId,
    eventId: json['eventId'] as String,
    eventTitle: (json['eventTitle'] ?? '') as String,
    eventLocation: (json['location'] ?? '') as String,
    eventStartsAt: json['startsAt'] == null
        ? null
        : DateTime.parse(json['startsAt'] as String).toUtc(),
    qrToken: (json['qrToken'] ?? '') as String,
    qrPayloadJson: qrPayloadJson,
    shortCode: (json['shortCode'] ?? '') as String,
    status: (json['status'] ?? 'ISSUED') as String,
    totalPaidCents: (json['totalPaidCents'] as num?)?.toInt() ?? 0,
    issuedAt: json['issuedAt'] == null
        ? null
        : DateTime.parse(json['issuedAt'] as String).toUtc(),
    checkedInAt: json['checkedInAt'] == null
        ? null
        : DateTime.parse(json['checkedInAt'] as String).toUtc(),
    syncOrigin: 'CONFIRMED_SERVER',
  );

  Map<String, Object?> toRow() => {
    'ticket_id': ticketId,
    'user_id': userId,
    'event_id': eventId,
    'event_title': eventTitle,
    'event_location': eventLocation,
    'event_starts_at': eventStartsAt?.toIso8601String(),
    'qr_token': qrToken,
    'qr_payload_json': qrPayloadJson,
    'short_code': shortCode,
    'status': status,
    'total_paid_cents': totalPaidCents,
    'issued_at': issuedAt?.toIso8601String(),
    'checked_in_at': checkedInAt?.toIso8601String(),
    'sync_origin': syncOrigin,
  };
}

/// Outcome of a purchase attempt: approved means a ticket was issued
/// (and persisted locally by the repository); declined means the test
/// profile rejected the payment — no ticket, no seat consumed (D02).
class PurchaseOutcome {
  const PurchaseOutcome({required this.payment, required this.ticket});

  final TicketPayment? payment;
  final IssuedTicket? ticket;

  bool get isApproved => ticket != null;

  /// User-facing explanation of a simulated rejection.
  String get declinedMessage => switch (payment?.rejectionReason) {
    'INSUFFICIENT_FUNDS_SIMULATED' =>
      'Tarjeta de prueba rechazada: fondos insuficientes simulados. '
          'No se emitió ningún ticket; puedes intentarlo de nuevo.',
    'EXPIRED_CARD_SIMULATED' =>
      'Tarjeta de prueba rechazada: tarjeta vencida simulada. '
          'No se emitió ningún ticket; puedes intentarlo de nuevo.',
    _ =>
      'Tarjeta de prueba rechazada. '
          'No se emitió ningún ticket; puedes intentarlo de nuevo.',
  };
}
