"""Endpoints de emisión de tickets y pago simbólico (STG-06, RF-010 a RF-012).

Emisión con autoridad de servidor: gratuita en eventos `FREE` abiertos y
compra simulada `+8 %` en eventos `PAID` usando solo los perfiles de
prueba de SAD/03 §3.4. Solo una aprobación crea el ticket; todo rechazo
deja cupo, emisión y saldos intactos. El `qr_token` nace en servidor con
256 bits CSPRNG, el ticket nace `ISSUED` con payload QR `v: 1`, y la
emisión es atómica: el descuento de cupo es una actualización condicional
(`issued_count < capacity`) dentro de la misma transacción que crea el
pago aprobado y el ticket (unicidad asistente-evento por restricción de
BD). Ningún PAN/CVV se persiste ni se loguea (RN-17, RNF10).
"""

from __future__ import annotations

import logging
import secrets
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.api.auth import get_current_user
from app.core.observability import log_event
from app.db.models import Event, SimulatedPayment, Ticket, User
from app.db.session import get_db
from app.schemas.tickets import TEST_CARD_PROFILES, PurchaseRequest

router = APIRouter(prefix="/api/v1", tags=["tickets"])
logger = logging.getLogger("stampgo-api")


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def _as_utc(value: datetime) -> datetime:
    return value.astimezone(timezone.utc) if value.tzinfo else value.replace(tzinfo=timezone.utc)


def _format_dt(value: datetime | None) -> str | None:
    if value is None:
        return None
    return _as_utc(value).strftime("%Y-%m-%dT%H:%M:%SZ")


def _fee_cents(base_price_cents: int) -> int:
    return (base_price_cents * 8 + 50) // 100  # RN-16: entero, sin flotantes.


def _raise_422(errors: dict[str, str]) -> None:
    """422 por campo con el sobre único de STG-03, sin filtrar la entrada."""
    raise RequestValidationError(
        errors=[
            {"loc": ("body", field), "msg": message, "type": "value_error"}
            for field, message in errors.items()
        ]
    )


def _conflict(detail: str) -> HTTPException:
    return HTTPException(status_code=status.HTTP_409_CONFLICT, detail=detail)


def _get_event_or_404(db: Session, event_id: uuid.UUID) -> Event:
    event = db.get(Event, event_id)
    if event is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Evento no encontrado")
    return event


def _check_issuable(db: Session, event: Event, attendee: User) -> None:
    """409 si el evento cerró, se llenó o el asistente ya tiene ticket."""
    if _utc_now() >= _as_utc(event.cutoff_at):
        raise _conflict("La lista de participantes ya cerró (fecha de corte cumplida)")
    if (event.issued_count or 0) >= event.capacity:
        raise _conflict("El evento no tiene cupos disponibles")
    existing = (
        db.query(Ticket.id)
        .filter(Ticket.event_id == event.id, Ticket.attendee_id == attendee.id)
        .first()
    )
    if existing is not None:
        raise _conflict("El asistente ya posee un ticket para este evento")


def _short_code(db: Session) -> str:
    """Código corto legible estilo SAD/03 (`STG-7A114E`), único en tickets."""
    while True:
        code = f"STG-{secrets.token_hex(3).upper()}"
        if db.query(Ticket.id).filter(Ticket.short_code == code).first() is None:
            return code


def _reserve_seat(db: Session, event: Event) -> bool:
    """Descuento atómico del cupo: solo si queda al menos uno (concurrencia)."""
    updated = (
        db.query(Event)
        .filter(Event.id == event.id, Event.issued_count < Event.capacity)
        .update({"issued_count": Event.issued_count + 1}, synchronize_session=False)
    )
    return updated == 1


def _ticket_payload(ticket: Ticket) -> dict:
    return {
        "ticketId": str(ticket.id),
        "eventId": str(ticket.event_id),
        "shortCode": ticket.short_code,
        "status": ticket.status,
        "issuedAt": _format_dt(ticket.issued_at),
        "qrPayload": {
            "v": 1,
            "eventId": str(ticket.event_id),
            "ticketId": str(ticket.id),
            "qrToken": ticket.qr_token,
        },
    }


def _payment_payload(payment: SimulatedPayment) -> dict:
    return {
        "paymentId": str(payment.id),
        "status": payment.status,
        "basePriceCents": payment.base_price_cents,
        "feeAmountCents": payment.fee_amount_cents,
        "totalAmountCents": payment.total_amount_cents,
        "cardBrand": payment.card_brand,
        "cardLast4Test": payment.card_last4_test,
    }


def _issue_ticket(
    db: Session, event: Event, attendee: User, payment: SimulatedPayment | None
) -> Ticket:
    """Crea el ticket `ISSUED` con `qr_token` CSPRNG de 256 bits (ADR-004)."""
    ticket = Ticket(
        event_id=event.id,
        attendee_id=attendee.id,
        payment_id=payment.id if payment else None,
        qr_token=secrets.token_urlsafe(32),
        short_code=_short_code(db),
        status="ISSUED",
    )
    db.add(ticket)
    db.flush()
    return ticket


@router.post("/events/{event_id}/tickets/free", status_code=status.HTTP_201_CREATED)
def issue_free_ticket(
    event_id: uuid.UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    event = _get_event_or_404(db, event_id)
    if event.modality != "FREE":
        raise _conflict("El evento no es gratuito: la emisión gratuita no aplica")
    _check_issuable(db, event, user)
    if not _reserve_seat(db, event):
        db.rollback()
        raise _conflict("El evento no tiene cupos disponibles")
    try:
        ticket = _issue_ticket(db, event, user, payment=None)
        db.commit()
    except IntegrityError:
        db.rollback()
        raise _conflict("El asistente ya posee un ticket para este evento") from None
    db.refresh(ticket)
    log_event(logger, "TICKET_FREE_ISSUED", user_id=str(user.id), event_id=str(event.id))
    return {"ticket": _ticket_payload(ticket)}


@router.post(
    "/events/{event_id}/tickets/purchase",
    status_code=status.HTTP_201_CREATED,
    response_model=None,
)
def purchase_ticket(
    event_id: uuid.UUID,
    payload: PurchaseRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict | JSONResponse:
    # El PAN/CVV ya validado no se usa más allá de esta evaluación (RN-17):
    # solo sobreviven marca de prueba y últimos 4 dígitos simbólicos.
    profile = TEST_CARD_PROFILES[payload.test_card_number]
    card_last4 = payload.test_card_number[-4:]
    del payload.test_card_number, payload.test_cvv

    event = _get_event_or_404(db, event_id)
    if event.modality != "PAID":
        raise _conflict("El evento no es pagado: la compra simulada no aplica")
    _check_issuable(db, event, user)

    fee = _fee_cents(event.base_price_cents)
    total = event.base_price_cents + fee
    if payload.expected_total_cents != total:
        _raise_422(
            {
                "expectedTotalCents": (
                    "El total esperado no coincide con el calculado por el servidor: "
                    f"base {event.base_price_cents} + comisión 8 % {fee} = {total} centavos."
                )
            }
        )

    if profile["status"] == "DECLINED":
        # D02: el intento queda registrado; sin ticket y con el cupo intacto.
        payment = SimulatedPayment(
            event_id=event.id,
            attendee_id=user.id,
            base_price_cents=event.base_price_cents,
            fee_amount_cents=fee,
            total_amount_cents=total,
            card_brand=profile["brand"],
            card_last4_test=card_last4,
            status="DECLINED",
            rejection_reason=profile["rejection_reason"],
        )
        db.add(payment)
        db.commit()
        db.refresh(payment)
        log_event(logger, "PAYMENT_DECLINED", user_id=str(user.id), event_id=str(event.id))
        body = _payment_payload(payment)
        body["rejectionReason"] = payment.rejection_reason
        return JSONResponse(status_code=status.HTTP_402_PAYMENT_REQUIRED, content={"payment": body})

    if not _reserve_seat(db, event):
        db.rollback()
        raise _conflict("El evento no tiene cupos disponibles")
    payment = SimulatedPayment(
        event_id=event.id,
        attendee_id=user.id,
        base_price_cents=event.base_price_cents,
        fee_amount_cents=fee,
        total_amount_cents=total,
        card_brand=profile["brand"],
        card_last4_test=card_last4,
        status="APPROVED",
    )
    db.add(payment)
    db.flush()
    try:
        ticket = _issue_ticket(db, event, user, payment=payment)
        db.commit()
    except IntegrityError:
        db.rollback()
        raise _conflict("El asistente ya posee un ticket para este evento") from None
    db.refresh(payment)
    db.refresh(ticket)
    log_event(logger, "TICKET_PURCHASED", user_id=str(user.id), event_id=str(event.id))
    return {"payment": _payment_payload(payment), "ticket": _ticket_payload(ticket)}


@router.get("/tickets/me")
def my_tickets(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    """Solo los tickets confirmados del asistente autenticado (RF-012)."""
    tickets = (
        db.query(Ticket)
        .filter(Ticket.attendee_id == user.id)
        .order_by(Ticket.issued_at.desc())
        .all()
    )
    result: list[dict] = []
    for ticket in tickets:
        event = ticket.event
        payload = _ticket_payload(ticket)
        payload.update(
            {
                "eventTitle": event.title if event else None,
                "location": event.location if event else None,
                "startsAt": _format_dt(event.starts_at) if event else None,
                "checkedInAt": _format_dt(ticket.checked_in_at),
                "totalPaidCents": ticket.payment.total_amount_cents if ticket.payment else 0,
                "qrToken": ticket.qr_token,
            }
        )
        result.append(payload)
    return result
