/// Event entity as returned by `/api/v1/events` (SAD/03 §3.3) plus the
/// create-draft input and roster entry used by gate download (RF-008).
class StampGoEvent {
  const StampGoEvent({
    required this.id,
    required this.creatorId,
    required this.title,
    required this.description,
    required this.location,
    required this.modality,
    required this.basePriceCents,
    required this.feeAmountCents,
    required this.totalAmountCents,
    required this.capacity,
    required this.issuedCount,
    required this.remainingCapacity,
    required this.startsAt,
    required this.originalCutoffAt,
    required this.cutoffAt,
    required this.status,
  });

  final String id;
  final String creatorId;
  final String title;
  final String description;
  final String location;

  /// `FREE` or `PAID` (closed enum from the contract).
  final String modality;
  final int basePriceCents;
  final int feeAmountCents;
  final int totalAmountCents;
  final int capacity;
  final int issuedCount;
  final int remainingCapacity;
  final DateTime startsAt;
  final DateTime originalCutoffAt;
  final DateTime cutoffAt;

  /// `OPEN` or `CUTOFF_CLOSED`, as computed by the server at read time.
  final String status;

  bool get isPaid => modality == 'PAID';
  bool get isFree => modality == 'FREE';

  /// Local display status recalculated by the current time: an event
  /// whose cutoff has passed reads `CUTOFF_CLOSED` even if nobody
  /// touched it (RF-009). The server value is the authority; the local
  /// cache applies the same rule to the stored cutoff.
  String statusAt(DateTime nowUtc) =>
      !nowUtc.toUtc().isBefore(cutoffAt.toUtc()) ? 'CUTOFF_CLOSED' : 'OPEN';

  factory StampGoEvent.fromJson(Map<String, dynamic> json) {
    DateTime parse(String key) => DateTime.parse(json[key] as String).toUtc();
    return StampGoEvent(
      id: json['id'] as String,
      creatorId: json['creatorId'] as String,
      title: json['title'] as String,
      description: (json['description'] ?? '') as String,
      location: json['location'] as String,
      modality: json['modality'] as String,
      basePriceCents: (json['basePriceCents'] as num).toInt(),
      feeAmountCents: (json['feeAmountCents'] as num? ?? 0).toInt(),
      totalAmountCents: (json['totalAmountCents'] as num? ?? 0).toInt(),
      capacity: (json['capacity'] as num).toInt(),
      issuedCount: (json['issuedCount'] as num? ?? 0).toInt(),
      remainingCapacity:
          (json['remainingCapacity'] as num? ??
                  (json['capacity'] as num).toInt() -
                      (json['issuedCount'] as num? ?? 0).toInt())
              .toInt(),
      startsAt: parse('startsAt'),
      originalCutoffAt: parse('originalCutoffAt'),
      cutoffAt: parse('cutoffAt'),
      status: (json['status'] ?? 'OPEN') as String,
    );
  }

  /// Cache row for `cached_events` (SAD/03 §3.2 column names).
  Map<String, Object?> toCacheRow(String syncedAtUtc) => {
    'id': id,
    'creator_id': creatorId,
    'title': title,
    'description': description,
    'location': location,
    'modality': modality,
    'base_price_cents': basePriceCents,
    'fee_amount_cents': feeAmountCents,
    'total_amount_cents': totalAmountCents,
    'capacity': capacity,
    'issued_count': issuedCount,
    'starts_at': startsAt.toIso8601String(),
    'original_cutoff_at': originalCutoffAt.toIso8601String(),
    'cutoff_at': cutoffAt.toIso8601String(),
    'status': status,
    'synced_at': syncedAtUtc,
  };

  factory StampGoEvent.fromCacheRow(Map<String, Object?> row) {
    DateTime parse(String key) => DateTime.parse(row[key] as String).toUtc();
    final capacity = (row['capacity'] as num?)?.toInt() ?? 0;
    final issued = (row['issued_count'] as num?)?.toInt() ?? 0;
    final remaining = capacity - issued;
    return StampGoEvent(
      id: row['id'] as String,
      creatorId: (row['creator_id'] ?? '') as String,
      title: (row['title'] ?? '') as String,
      description: (row['description'] ?? '') as String,
      location: (row['location'] ?? '') as String,
      modality: (row['modality'] ?? 'FREE') as String,
      basePriceCents: (row['base_price_cents'] as num?)?.toInt() ?? 0,
      feeAmountCents: (row['fee_amount_cents'] as num?)?.toInt() ?? 0,
      totalAmountCents: (row['total_amount_cents'] as num?)?.toInt() ?? 0,
      capacity: capacity,
      issuedCount: issued,
      remainingCapacity: remaining > 0 ? remaining : 0,
      startsAt: parse('starts_at'),
      originalCutoffAt: parse('original_cutoff_at'),
      cutoffAt: parse('cutoff_at'),
      status: (row['status'] ?? 'OPEN') as String,
    );
  }

  Map<String, Object?> toCreateJson() => {
    'title': title,
    'description': description,
    'location': location,
    'modality': modality,
    'basePriceCents': basePriceCents,
    'capacity': capacity,
    'startsAt': startsAt.toUtc().toIso8601String(),
    'cutoffAt': cutoffAt.toUtc().toIso8601String(),
  };
}

/// One entry of the closed roster downloaded for offline gate use.
class RosterEntry {
  const RosterEntry({
    required this.ticketId,
    required this.qrToken,
    required this.shortCode,
    required this.attendeeName,
    required this.attendeeEmail,
    required this.status,
    required this.issuedAt,
    required this.checkedInAt,
  });

  final String ticketId;
  final String qrToken;
  final String shortCode;
  final String attendeeName;
  final String attendeeEmail;
  final String status;

  /// Null for rows read from the local roster cache, whose schema
  /// (SAD/03 §3.2) does not store the issuance time.
  final DateTime? issuedAt;
  final DateTime? checkedInAt;

  factory RosterEntry.fromJson(Map<String, dynamic> json) => RosterEntry(
    ticketId: json['ticketId'] as String,
    qrToken: json['qrToken'] as String,
    shortCode: (json['shortCode'] ?? '') as String,
    attendeeName: (json['attendeeName'] ?? '') as String,
    attendeeEmail: (json['attendeeEmail'] ?? '') as String,
    status: (json['status'] ?? 'ISSUED') as String,
    issuedAt: json['issuedAt'] == null
        ? null
        : DateTime.parse(json['issuedAt'] as String).toUtc(),
    checkedInAt: json['checkedInAt'] == null
        ? null
        : DateTime.parse(json['checkedInAt'] as String).toUtc(),
  );

  /// Cache row for `closed_roster_entries` (SAD/03 §3.2).
  Map<String, Object?> toCacheRow(String eventId) => {
    'ticket_id': ticketId,
    'event_id': eventId,
    'qr_token': qrToken,
    'short_code': shortCode,
    'attendee_name': attendeeName,
    'attendee_email': attendeeEmail,
    'status': status,
    'checked_in_at': checkedInAt?.toIso8601String(),
    'sync_state': 'SYNCED',
  };
}

/// Create-event input; [validate] mirrors the server contract
/// (title 3..100, location 3..140, description ≤1000, capacity ≥1,
/// FREE price 0, PAID ≥ 50 cents, future cutoff ≤ startsAt).
class EventDraft {
  const EventDraft({
    required this.title,
    required this.description,
    required this.location,
    required this.modality,
    required this.basePriceCents,
    required this.capacity,
    required this.startsAt,
    required this.cutoffAt,
  });

  final String title;
  final String description;
  final String location;
  final String modality;
  final int basePriceCents;
  final int capacity;
  final DateTime startsAt;
  final DateTime cutoffAt;

  int get feeAmountCents =>
      modality == 'PAID' ? (basePriceCents * 8 + 50) ~/ 100 : 0;
  int get totalAmountCents => basePriceCents + feeAmountCents;

  Map<String, String> validate(DateTime nowUtc) {
    final errors = <String, String>{};
    if (title.trim().length < 3 || title.trim().length > 100) {
      errors['title'] = 'El título debe tener entre 3 y 100 caracteres.';
    }
    if (description.trim().length > 1000) {
      errors['description'] =
          'La descripción debe tener como máximo 1000 caracteres.';
    }
    if (location.trim().length < 3 || location.trim().length > 140) {
      errors['location'] = 'El lugar debe tener entre 3 y 140 caracteres.';
    }
    if (capacity < 1) {
      errors['capacity'] = 'El cupo máximo debe ser al menos 1.';
    }
    if (modality == 'FREE' && basePriceCents != 0) {
      errors['basePriceCents'] =
          'Un evento gratuito debe tener precio base cero.';
    }
    if (modality == 'PAID' && basePriceCents < 50) {
      errors['basePriceCents'] =
          'Un evento pagado debe tener un precio base mínimo de 50 centavos.';
    }
    if (!cutoffAt.toUtc().isAfter(nowUtc.toUtc())) {
      errors['cutoffAt'] = 'La fecha de corte debe ser futura.';
    } else if (cutoffAt.isAfter(startsAt)) {
      errors['cutoffAt'] =
          'La fecha de corte no puede ser posterior al inicio del evento.';
    }
    return errors;
  }

  Map<String, Object?> toCreateJson() => {
    'title': title,
    'description': description,
    'location': location,
    'modality': modality,
    'basePriceCents': basePriceCents,
    'capacity': capacity,
    'startsAt': startsAt.toUtc().toIso8601String(),
    'cutoffAt': cutoffAt.toUtc().toIso8601String(),
  };

  StampGoEvent toEventStub(String id, String creatorId) => StampGoEvent(
    id: id,
    creatorId: creatorId,
    title: title,
    description: description,
    location: location,
    modality: modality,
    basePriceCents: basePriceCents,
    feeAmountCents: feeAmountCents,
    totalAmountCents: totalAmountCents,
    capacity: capacity,
    issuedCount: 0,
    remainingCapacity: capacity,
    startsAt: startsAt,
    originalCutoffAt: cutoffAt,
    cutoffAt: cutoffAt,
    status: 'OPEN',
  );
}
