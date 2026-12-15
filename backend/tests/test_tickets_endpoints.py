"""STG-06: emisión gratuita, pago simbólico +8 % y `qr_token` 256-bit.

Cuentas y eventos se crean siempre a través de los contratos HTTP
(`/register`, `/events`); ninguna aprobación se simula sembrando filas.
"""

from __future__ import annotations

import threading
import uuid
from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from app.db.models import Event, SimulatedPayment, Ticket, User
from app.db.session import SessionLocal
from app.main import app

client = TestClient(app)

APPROVED_VISA = "4111111111111111"
APPROVED_MC = "5555555555554444"
DECLINED_FUNDS = "4000000000000002"
DECLINED_EXPIRED = "4000000000000069"


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _iso(value: datetime) -> str:
    return value.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _register() -> tuple[str, str]:
    email = f"user_{uuid.uuid4().hex[:10]}@stampgo.test"
    response = client.post(
        "/api/v1/auth/register",
        json={"fullName": "Asistente Demo", "email": email, "password": "stampgo123"},
    )
    assert response.status_code == 201, response.text
    body = response.json()
    return body["session"]["accessToken"], body["user"]["userId"]


def _headers(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def _create_event(token: str, *, modality: str = "PAID", base_price_cents: int = 2500,
                  capacity: int = 10, cutoff_delta: timedelta = timedelta(days=3)) -> dict:
    now = _now()
    response = client.post(
        "/api/v1/events",
        json={
            "title": "Festival Indie Terraza Sur",
            "description": "Concierto al aire libre",
            "location": "Terraza La Floresta, Quito",
            "modality": modality,
            "basePriceCents": base_price_cents,
            "capacity": capacity,
            "startsAt": _iso(now + timedelta(days=5)),
            "cutoffAt": _iso(now + cutoff_delta),
        },
        headers=_headers(token),
    )
    assert response.status_code == 201, response.text
    return response.json()


def _purchase_body(card: str = APPROVED_VISA, expected_total: int = 2700) -> dict:
    return {
        "testCardNumber": card,
        "testCardHolder": "Asistente Demo",
        "testExpiry": "12/28",
        "testCvv": "123",
        "expectedTotalCents": expected_total,
    }


def _purchase(token: str, event_id: str, **kwargs):
    return client.post(
        f"/api/v1/events/{event_id}/tickets/purchase",
        json=_purchase_body(**kwargs),
        headers=_headers(token),
    )


def _free(token: str, event_id: str):
    return client.post(f"/api/v1/events/{event_id}/tickets/free", headers=_headers(token))


def _event_row(event_id: str) -> Event:
    db = SessionLocal()
    try:
        event = db.get(Event, uuid.UUID(event_id))
        assert event is not None
        db.expunge(event)
        return event
    finally:
        db.close()


def _close_event(event_id: str) -> None:
    """Simula el paso del tiempo: el corte ya se cumplió en la fila."""
    db = SessionLocal()
    try:
        event = db.get(Event, uuid.UUID(event_id))
        assert event is not None
        event.cutoff_at = _now() - timedelta(minutes=1)
        event.original_cutoff_at = event.cutoff_at
        db.commit()
    finally:
        db.close()


# ------------------------------------------------------------------ emisión


def test_free_ticket_issues_qr_token_256_and_decrements_seat():
    organizer, _ = _register()
    attendee, _ = _register()
    event = _create_event(organizer, modality="FREE", base_price_cents=0)

    response = _free(attendee, event["id"])
    assert response.status_code == 201, response.text
    ticket = response.json()["ticket"]
    assert ticket["eventId"] == event["id"]
    assert ticket["status"] == "ISSUED"
    assert ticket["shortCode"].startswith("STG-")
    assert ticket["issuedAt"].endswith("Z")

    payload = ticket["qrPayload"]
    assert payload["v"] == 1
    assert payload["eventId"] == event["id"] and payload["ticketId"] == ticket["ticketId"]
    assert len(payload["qrToken"]) >= 43  # token_urlsafe(32) ≈ 256 bits

    assert _event_row(event["id"]).issued_count == 1

    me = client.get("/api/v1/tickets/me", headers=_headers(attendee))
    assert me.status_code == 200
    assert [row["ticketId"] for row in me.json()] == [ticket["ticketId"]]
    assert me.json()[0]["totalPaidCents"] == 0
    assert me.json()[0]["eventTitle"] == event["title"]


def test_purchase_approved_records_exact_8pct_and_issues_ticket():
    organizer, _ = _register()
    attendee, attendee_id = _register()
    event = _create_event(organizer, base_price_cents=2500)

    response = _purchase(attendee, event["id"])
    assert response.status_code == 201, response.text
    body = response.json()
    assert body["payment"]["status"] == "APPROVED"
    assert body["payment"]["basePriceCents"] == 2500
    assert body["payment"]["feeAmountCents"] == 200
    assert body["payment"]["totalAmountCents"] == 2700
    assert body["payment"]["cardBrand"] == "VISA_TEST"
    assert body["payment"]["cardLast4Test"] == "1111"
    assert APPROVED_VISA not in response.text and "123" not in response.text.replace("2700", "")

    ticket = body["ticket"]
    assert ticket["qrPayload"]["qrToken"]
    assert _event_row(event["id"]).issued_count == 1

    db = SessionLocal()
    try:
        payment = db.query(SimulatedPayment).filter_by(attendee_id=uuid.UUID(attendee_id)).one()
        assert payment.card_last4_test == "1111"
        assert not hasattr(payment, "test_card_number")  # RN-17: sin PAN ni CVV
        stored_ticket = db.get(Ticket, uuid.UUID(ticket["ticketId"]))
        assert stored_ticket.payment_id == payment.id
    finally:
        db.close()

    me = client.get("/api/v1/tickets/me", headers=_headers(attendee)).json()
    assert me[0]["totalPaidCents"] == 2700


def test_purchase_fee_rounding_at_cent_boundary():
    organizer, _ = _register()
    attendee, _ = _register()
    # base 63 -> fee (63*8+50)//100 = 5 -> total 68 (borde de redondeo half-up-half)
    event = _create_event(organizer, base_price_cents=63)
    response = _purchase(attendee, event["id"], card=APPROVED_MC, expected_total=68)
    assert response.status_code == 201, response.text
    assert response.json()["payment"]["feeAmountCents"] == 5
    assert response.json()["payment"]["cardBrand"] == "MASTERCARD_TEST"


def test_purchase_declined_cards_return_402_without_ticket_or_seat_change():
    organizer, _ = _register()
    attendee, _ = _register()
    event = _create_event(organizer)

    for card, reason in (
        (DECLINED_FUNDS, "INSUFFICIENT_FUNDS_SIMULATED"),
        (DECLINED_EXPIRED, "EXPIRED_CARD_SIMULATED"),
    ):
        response = _purchase(attendee, event["id"], card=card)
        assert response.status_code == 402, response.text
        payment = response.json()["payment"]
        assert payment["status"] == "DECLINED"
        assert payment["rejectionReason"] == reason
        assert "ticket" not in response.json()
        assert card not in response.text

    assert _event_row(event["id"]).issued_count == 0
    assert client.get("/api/v1/tickets/me", headers=_headers(attendee)).json() == []
    # La aprobación posterior sobre el mismo evento sí emite (reintento D02).
    assert _purchase(attendee, event["id"]).status_code == 201


def test_purchase_with_wrong_expected_total_is_422_and_issues_nothing():
    organizer, _ = _register()
    attendee, _ = _register()
    event = _create_event(organizer, base_price_cents=2500)

    response = _purchase(attendee, event["id"], expected_total=2500)
    assert response.status_code == 422
    assert "expectedTotalCents" in response.json()["errors"]
    assert _event_row(event["id"]).issued_count == 0
    assert client.get("/api/v1/tickets/me", headers=_headers(attendee)).json() == []


def test_card_outside_test_catalog_or_malformed_fields_return_422_per_field():
    organizer, _ = _register()
    attendee, _ = _register()
    event = _create_event(organizer)

    real_looking = _purchase(attendee, event["id"], card="4242424242424242")
    assert real_looking.status_code == 422
    assert "testCardNumber" in real_looking.json()["errors"]

    body = _purchase_body()
    body.update({"testExpiry": "13/99", "testCvv": "12"})
    malformed = client.post(
        f"/api/v1/events/{event['id']}/tickets/purchase", json=body, headers=_headers(attendee)
    )
    assert malformed.status_code == 422
    assert set(malformed.json()["errors"]) == {"testExpiry", "testCvv"}
    assert _event_row(event["id"]).issued_count == 0


# ------------------------------------------------------------------- cupos


def test_duplicate_ticket_same_attendee_returns_409_free_and_paid():
    organizer, _ = _register()
    attendee, _ = _register()
    free_event = _create_event(organizer, modality="FREE", base_price_cents=0)
    assert _free(attendee, free_event["id"]).status_code == 201
    assert _free(attendee, free_event["id"]).status_code == 409

    paid_event = _create_event(organizer)
    assert _purchase(attendee, paid_event["id"]).status_code == 201
    assert _purchase(attendee, paid_event["id"]).status_code == 409
    assert _event_row(paid_event["id"]).issued_count == 1


def test_full_event_and_closed_event_return_409():
    organizer, _ = _register()
    first, _ = _register()
    second, _ = _register()
    tiny = _create_event(organizer, modality="FREE", base_price_cents=0, capacity=1)
    assert _free(first, tiny["id"]).status_code == 201
    assert _free(second, tiny["id"]).status_code == 409  # sin cupo

    paid = _create_event(organizer)
    _close_event(paid["id"])
    assert _purchase(second, paid["id"]).status_code == 409  # tras el corte


def test_modality_mismatch_returns_409():
    organizer, _ = _register()
    attendee, _ = _register()
    free_event = _create_event(organizer, modality="FREE", base_price_cents=0)
    paid_event = _create_event(organizer)
    assert _purchase(attendee, free_event["id"], expected_total=0).status_code == 409
    assert _free(attendee, paid_event["id"]).status_code == 409


def test_concurrent_purchases_for_last_seat_issue_exactly_one_ticket():
    organizer, _ = _register()
    attendee_a, _ = _register()
    attendee_b, _ = _register()
    event = _create_event(organizer, capacity=1)

    results: dict[str, int] = {}

    def buy(name: str, token: str) -> None:
        local = TestClient(app)
        response = local.post(
            f"/api/v1/events/{event['id']}/tickets/purchase",
            json=_purchase_body(),
            headers=_headers(token),
        )
        results[name] = response.status_code

    threads = [
        threading.Thread(target=buy, args=("a", attendee_a)),
        threading.Thread(target=buy, args=("b", attendee_b)),
    ]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join()

    assert sorted(results.values()) == [201, 409], results
    assert _event_row(event["id"]).issued_count == 1


def test_unknown_event_returns_404_and_unauthenticated_returns_401():
    attendee, _ = _register()
    unknown = str(uuid.uuid4())
    assert _free(attendee, unknown).status_code == 404
    assert _purchase(attendee, unknown).status_code == 404
    assert client.post(f"/api/v1/events/{unknown}/tickets/free").status_code == 401
    assert client.post(f"/api/v1/events/{unknown}/tickets/purchase", json=_purchase_body()).status_code == 401
    assert client.get("/api/v1/tickets/me").status_code == 401


def test_my_tickets_returns_only_own_tickets():
    organizer, _ = _register()
    attendee, _ = _register()
    stranger, _ = _register()
    free_event = _create_event(organizer, modality="FREE", base_price_cents=0)
    paid_event = _create_event(organizer)
    assert _free(attendee, free_event["id"]).status_code == 201
    assert _purchase(attendee, paid_event["id"]).status_code == 201

    mine = client.get("/api/v1/tickets/me", headers=_headers(attendee)).json()
    assert len(mine) == 2
    assert {row["eventId"] for row in mine} == {free_event["id"], paid_event["id"]}
    assert client.get("/api/v1/tickets/me", headers=_headers(stranger)).json() == []
