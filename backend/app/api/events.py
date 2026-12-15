"""Endpoints `/api/v1/events/*` (STG-05, RF-006 a RF-009).

Gestión de eventos del organizador: creación `FREE`/`PAID` con
`originalCutoffAt = cutoffAt`, listado y detalle con el estado recalculado
a la hora actual (`CUTOFF_CLOSED` cuando `now >= cutoffAt`, aunque nadie lo
haya tocado), ajuste de corte dentro del margen de ±24 h respecto al
original y padrón cerrado solo para el creador y solo tras el corte.
Montos siempre en centavos enteros; el desglose `+8 %` se calcula en
servidor con la regla entera `(base * 8 + 50) // 100` (RN-16).
"""

from __future__ import annotations

import logging
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.exceptions import RequestValidationError
from sqlalchemy import or_
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.api.auth import get_current_user
from app.core.observability import log_event
from app.db.models import CheckinSyncOp, Event, Ticket, User
from app.db.session import get_db
from app.schemas.events import CutoffUpdateRequest, EventCreateRequest

router = APIRouter(prefix="/api/v1/events", tags=["events"])
logger = logging.getLogger("stampgo-api")

_PAID_MIN_CENTS = 50  # Mínimo PAID de la fuente dueña (SAD/03 §3.1 y models.Event).
_CUTOFF_WINDOW_SECONDS = 24 * 60 * 60


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def _as_utc(value: datetime) -> datetime:
    return value.astimezone(timezone.utc) if value.tzinfo else value.replace(tzinfo=timezone.utc)


def _format_dt(value: datetime | None) -> str | None:
    if value is None:
        return None
    return _as_utc(value).strftime("%Y-%m-%dT%H:%M:%SZ")


def _computed_status(event: Event, now: datetime) -> str:
    """Transición por hora actual, sin depender de un toque manual (RF-009)."""
    return "CUTOFF_CLOSED" if now >= _as_utc(event.cutoff_at) else "OPEN"


def _fee_cents(event: Event) -> int:
    if event.modality != "PAID":
        return 0
    return (event.base_price_cents * 8 + 50) // 100


def _event_payload(event: Event, now: datetime | None = None) -> dict:
    now = now or _utc_now()
    issued = event.issued_count or 0
    fee = _fee_cents(event)
    return {
        "id": str(event.id),
        "creatorId": str(event.creator_id),
        "title": event.title,
        "description": event.description,
        "location": event.location,
        "modality": event.modality,
        "basePriceCents": event.base_price_cents,
        "feeAmountCents": fee,
        "totalAmountCents": event.base_price_cents + fee,
        "capacity": event.capacity,
        "issuedCount": issued,
        "remainingCapacity": max(event.capacity - issued, 0),
        "startsAt": _format_dt(event.starts_at),
        "originalCutoffAt": _format_dt(event.original_cutoff_at),
        "cutoffAt": _format_dt(event.cutoff_at),
        "status": _computed_status(event, now),
        "createdAt": _format_dt(event.created_at),
        "updatedAt": _format_dt(event.updated_at),
    }


def _raise_422(errors: dict[str, str]) -> None:
    """422 por campo con el sobre único de STG-03, sin filtrar la entrada."""
    raise RequestValidationError(
        errors=[
            {"loc": ("body", field), "msg": message, "type": "value_error"}
            for field, message in errors.items()
        ]
    )


def _get_event_or_404(db: Session, event_id: uuid.UUID) -> Event:
    event = db.get(Event, event_id)
    if event is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Evento no encontrado")
    return event


def _require_creator(event: Event, user: User) -> None:
    if event.creator_id != user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Solo el organizador creador puede realizar esta operación",
        )


@router.get("")
def list_events(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    now = _utc_now()
    events = db.query(Event).order_by(Event.starts_at.asc(), Event.created_at.asc()).all()
    return [_event_payload(event, now) for event in events]


@router.post("", status_code=status.HTTP_201_CREATED)
def create_event(
    payload: EventCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    errors: dict[str, str] = {}
    if payload.modality == "FREE" and payload.base_price_cents != 0:
        errors["basePriceCents"] = "Un evento gratuito debe tener precio base cero."
    elif payload.modality == "PAID" and payload.base_price_cents < _PAID_MIN_CENTS:
        errors["basePriceCents"] = (
            f"Un evento pagado debe tener un precio base mínimo de {_PAID_MIN_CENTS} centavos."
        )

    now = _utc_now()
    starts_at = _as_utc(payload.starts_at)
    cutoff_at = _as_utc(payload.cutoff_at)
    if cutoff_at <= now:
        errors["cutoffAt"] = "La fecha de corte debe ser futura."
    elif cutoff_at > starts_at:
        errors["cutoffAt"] = "La fecha de corte no puede ser posterior al inicio del evento."
    if errors:
        _raise_422(errors)

    event = Event(
        creator_id=user.id,
        title=payload.title,
        description=payload.description,
        location=payload.location,
        modality=payload.modality,
        base_price_cents=payload.base_price_cents,
        capacity=payload.capacity,
        issued_count=0,
        starts_at=starts_at,
        original_cutoff_at=cutoff_at,
        cutoff_at=cutoff_at,
        status="OPEN",
    )
    db.add(event)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        _raise_422({"basePriceCents": "El precio base no cumple las reglas del evento."})
    db.refresh(event)
    log_event(logger, "EVENT_CREATED", user_id=str(user.id), event_id=str(event.id))
    return _event_payload(event, now)


@router.get("/{event_id}")
def get_event(
    event_id: uuid.UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    return _event_payload(_get_event_or_404(db, event_id))


@router.patch("/{event_id}/cutoff")
def update_cutoff(
    event_id: uuid.UUID,
    payload: CutoffUpdateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    event = _get_event_or_404(db, event_id)
    _require_creator(event, user)

    has_checkins = (
        db.query(Ticket.id)
        .filter(
            Ticket.event_id == event.id,
            or_(Ticket.status == "USED", Ticket.checked_in_at.isnot(None)),
        )
        .first()
    ) or db.query(CheckinSyncOp.operation_id).filter(CheckinSyncOp.event_id == event.id).first()
    if has_checkins is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="No se puede ajustar el corte: ya hay check-ins registrados en el evento",
        )

    new_cutoff = _as_utc(payload.cutoff_at)
    errors: dict[str, str] = {}
    delta_seconds = abs((new_cutoff - _as_utc(event.original_cutoff_at)).total_seconds())
    if delta_seconds > _CUTOFF_WINDOW_SECONDS:
        errors["cutoffAt"] = (
            "La fecha de corte no puede desplazarse más de 24 horas respecto a la fecha original."
        )
    elif new_cutoff > _as_utc(event.starts_at):
        errors["cutoffAt"] = "La fecha de corte no puede ser posterior al inicio del evento."
    if errors:
        _raise_422(errors)

    now = _utc_now()
    event.cutoff_at = new_cutoff
    event.status = _computed_status(event, now)
    db.commit()
    db.refresh(event)
    log_event(logger, "EVENT_CUTOFF_UPDATED", user_id=str(user.id), event_id=str(event.id))
    return _event_payload(event, now)


@router.get("/{event_id}/roster")
def get_roster(
    event_id: uuid.UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    event = _get_event_or_404(db, event_id)
    _require_creator(event, user)

    now = _utc_now()
    if now < _as_utc(event.cutoff_at):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="El padrón definitivo solo está disponible tras cumplirse la fecha de corte",
        )

    tickets = (
        db.query(Ticket)
        .filter(Ticket.event_id == event.id)
        .order_by(Ticket.issued_at.asc(), Ticket.id.asc())
        .all()
    )
    log_event(logger, "EVENT_ROSTER_DOWNLOADED", user_id=str(user.id), event_id=str(event.id))
    return {
        "eventId": str(event.id),
        "status": "CUTOFF_CLOSED",
        "cutoffAt": _format_dt(event.cutoff_at),
        "total": len(tickets),
        "tickets": [
            {
                "ticketId": str(ticket.id),
                "attendeeId": str(ticket.attendee_id),
                "attendeeName": ticket.attendee.full_name if ticket.attendee else None,
                "attendeeEmail": ticket.attendee.email if ticket.attendee else None,
                "qrToken": ticket.qr_token,
                "shortCode": ticket.short_code,
                "status": ticket.status,
                "issuedAt": _format_dt(ticket.issued_at),
                "checkedInAt": _format_dt(ticket.checked_in_at),
            }
            for ticket in tickets
        ],
    }
