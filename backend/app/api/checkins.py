"""Endpoint idempotente de sincronización de check-ins (STG-07, RF-016).

`POST /api/v1/events/{id}/checkins/sync` (solo el creador) reconcilia en
una sola operación el lote capturado offline en S06: reenviar el mismo
lote N veces produce exactamente el mismo resultado que enviarlo una
vez. La deduplicación es por `operation_id` (PK de `checkin_sync_ops`)
y por la transición monotónica `ISSUED → USED`: el primer
`checkedInAt` gana siempre y nunca se mueve. Cada registro inválido se
rechaza individualmente con su motivo, sin invalidar a los válidos ni
dejar mutaciones parciales silenciosas. Ningún token se loguea (RNF10).
"""

from __future__ import annotations

import logging
import secrets
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.api.auth import get_current_user
from app.core.observability import log_event
from app.db.models import CheckinSyncOp, Event, Ticket, User
from app.db.session import get_db
from app.schemas.checkins import CheckinRecordRequest, CheckinSyncRequest

router = APIRouter(prefix="/api/v1/events/{event_id}/checkins", tags=["checkins"])
logger = logging.getLogger("stampgo-api")


def _format_dt(value: datetime) -> str:
    return value.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _parse_uuid(raw: str) -> uuid.UUID | None:
    try:
        return uuid.UUID(raw)
    except (ValueError, AttributeError, TypeError):
        return None


def _parse_checked_in_at(raw: str) -> datetime | None:
    try:
        parsed = datetime.fromisoformat(raw.replace("Z", "+00:00"))
    except ValueError:
        return None
    if parsed.tzinfo is None:
        return None
    return parsed.astimezone(timezone.utc)


def _rejected(record: CheckinRecordRequest, reason: str, message: str, **extra: object) -> dict:
    entry: dict[str, object] = {
        "operationId": record.operation_id,
        "ticketId": record.ticket_id,
        "reason": reason,
        "message": message,
    }
    entry.update(extra)
    return entry


@router.post("/sync")
def sync_checkins(
    event_id: uuid.UUID,
    payload: CheckinSyncRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    event = db.get(Event, event_id)
    if event is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Evento no encontrado")
    if event.creator_id != user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Solo el organizador creador puede sincronizar check-ins",
        )

    now = datetime.now(timezone.utc)
    applied: list[str] = []
    already_processed: list[str] = []
    rejected: list[dict] = []

    for record in payload.records:
        operation_uuid = _parse_uuid(record.operation_id)
        if operation_uuid is None:
            rejected.append(
                _rejected(record, "INVALID_OPERATION_ID", "El operationId no es un UUID válido.")
            )
            continue
        ticket_uuid = _parse_uuid(record.ticket_id)
        if ticket_uuid is None:
            rejected.append(
                _rejected(record, "INVALID_TICKET_ID", "El ticketId no es un UUID válido.")
            )
            continue
        checked_in_at = _parse_checked_in_at(record.checked_in_at)
        if checked_in_at is None:
            rejected.append(
                _rejected(
                    record,
                    "INVALID_CHECKED_IN_AT",
                    "checkedInAt debe ser una fecha ISO-8601 UTC válida.",
                )
            )
            continue

        existing_op = db.get(CheckinSyncOp, operation_uuid)
        if existing_op is not None:
            if existing_op.ticket_id == ticket_uuid and existing_op.event_id == event.id:
                already_processed.append(str(operation_uuid))
            else:
                rejected.append(
                    _rejected(
                        record,
                        "OPERATION_ID_CONFLICT",
                        "El operationId ya fue procesado con otro ticket o evento.",
                    )
                )
            continue

        ticket = db.get(Ticket, ticket_uuid)
        if ticket is None or ticket.event_id != event.id:
            rejected.append(
                _rejected(record, "TICKET_NOT_FOUND", "El ticket no pertenece a este evento.")
            )
            continue
        if not secrets.compare_digest(ticket.qr_token, record.qr_token):
            rejected.append(
                _rejected(record, "QR_TOKEN_MISMATCH", "El qrToken no corresponde al ticket.")
            )
            continue
        if ticket.status == "USED":
            rejected.append(
                _rejected(
                    record,
                    "TICKET_ALREADY_USED",
                    "El ticket ya fue utilizado; el primer ingreso conserva su hora.",
                    checkedInAt=_format_dt(ticket.checked_in_at)
                    if ticket.checked_in_at
                    else None,
                )
            )
            continue

        ticket.status = "USED"
        ticket.checked_in_at = checked_in_at
        ticket.synced_at = now
        db.add(
            CheckinSyncOp(
                operation_id=operation_uuid,
                event_id=event.id,
                ticket_id=ticket.id,
                checked_in_at=checked_in_at,
                received_at=now,
            )
        )
        try:
            db.flush()
        except IntegrityError:
            # Concurrent replay of the same operation won the race: the
            # ledger row is the idempotency truth after rollback.
            db.rollback()
            if db.get(CheckinSyncOp, operation_uuid) is not None:
                already_processed.append(str(operation_uuid))
            else:
                rejected.append(
                    _rejected(record, "TICKET_ALREADY_USED", "El ticket ya fue utilizado.")
                )
            continue
        applied.append(str(operation_uuid))

    db.commit()
    log_event(
        logger,
        "CHECKINS_SYNCED",
        user_id=str(user.id),
        event_id=str(event.id),
        applied=len(applied),
        already_processed=len(already_processed),
        rejected=len(rejected),
    )
    return {
        "eventId": str(event.id),
        "serverSyncedAt": _format_dt(now),
        "appliedOperationIds": applied,
        "alreadyProcessedOperationIds": already_processed,
        "rejectedRecords": rejected,
    }
