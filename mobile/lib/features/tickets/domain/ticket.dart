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
