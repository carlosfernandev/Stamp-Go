"""STG-05: eventos, ajuste de corte ±24 h y padrón cerrado (`/roster`).

Las cuentas y los eventos se crean siempre a través de los contratos HTTP;
los tickets del padrón se insertan vía ORM porque su emisión es STG-06 y aún
no existe endpoint (el padrón en sí se verifica solo por contrato).
"""

from __future__ import annotations

import uuid
from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from app.db.models import Event, Ticket, User
from app.db.session import SessionLocal
from app.main import app

client = TestClient(app)


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _iso(value: datetime) -> str:
    return value.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _register() -> tuple[str, str]:
    """Devuelve (token, user_id) registrando una cuenta real por contrato."""
    email = f"org_{uuid.uuid4().hex[:10]}@stampgo.test"
    response = client.post(
        "/api/v1/auth/register",
        json={"fullName": "Organizador Demo", "email": email, "password": "stampgo123"},
    )
    assert response.status_code == 201, response.text
    body = response.json()
    return body["session"]["accessToken"], body["user"]["userId"]


def _headers(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def _event_payload(**overrides: object) -> dict:
    now = _now()
    payload: dict = {
        "title": "Festival Indie Terraza Sur",
        "description": "Concierto al aire libre",
        "location": "Terraza La Floresta, Quito",
        "modality": "PAID",
        "basePriceCents": 2500,
        "capacity": 50,
        "startsAt": _iso(now + timedelta(days=5)),
        "cutoffAt": _iso(now + timedelta(days=3)),
    }
    payload.update(overrides)
    return payload


def _create_event(token: str, **overrides: object):
    return client.post("/api/v1/events", json=_event_payload(**overrides), headers=_headers(token))


def _set_cutoff_in_db(event_id: str, cutoff_at: datetime) -> None:
    db = SessionLocal()
    try:
        event = db.get(Event, uuid.UUID(event_id))
        assert event is not None
        event.cutoff_at = cutoff_at
        event.original_cutoff_at = cutoff_at
        db.commit()
    finally:
        db.close()


def _insert_ticket(event_id: str, attendee_email: str, **overrides: object) -> str:
    db = SessionLocal()
    try:
        attendee = db.query(User).filter(User.email == attendee_email).one()
        event = db.get(Event, uuid.UUID(event_id))
        assert event is not None
        ticket = Ticket(
            event_id=event.id,
            attendee_id=attendee.id,
            qr_token=f"tok_{uuid.uuid4().hex}",
            short_code=f"STG-{uuid.uuid4().hex[:6].upper()}",
            status=overrides.pop("status", "ISSUED"),
            checked_in_at=overrides.pop("checked_in_at", None),
            **overrides,
        )
        db.add(ticket)
        event.issued_count = (event.issued_count or 0) + 1
        db.commit()
        return str(ticket.id)
    finally:
        db.close()


def _register_attendee() -> str:
    email = f"asistente_{uuid.uuid4().hex[:10]}@stampgo.test"
    response = client.post(
        "/api/v1/auth/register",
        json={"fullName": "Asistente Demo", "email": email, "password": "stampgo123"},
    )
    assert response.status_code == 201, response.text
    return email


# ---------------------------------------------------------------- creación


def test_create_paid_event_returns_201_with_8pct_breakdown_and_equal_cutoffs():
    token, user_id = _register()
    payload = _event_payload()
    response = _create_event(token)
    assert response.status_code == 201, response.text
    body = response.json()
    assert body["creatorId"] == user_id
    assert body["modality"] == "PAID"
    assert body["basePriceCents"] == 2500
    assert body["feeAmountCents"] == 200  # (2500*8+50)//100
    assert body["totalAmountCents"] == 2700
    assert body["capacity"] == 50 and body["issuedCount"] == 0
    assert body["remainingCapacity"] == 50
    assert body["status"] == "OPEN"
    assert body["cutoffAt"] == payload["cutoffAt"] == body["originalCutoffAt"]
    assert body["startsAt"].endswith("Z") and body["cutoffAt"].endswith("Z")


def test_create_free_event_returns_201_with_zero_price():
    token, _ = _register()
    response = _create_event(token, modality="FREE", basePriceCents=0)
    assert response.status_code == 201, response.text
    body = response.json()
    assert body["modality"] == "FREE"
    assert body["basePriceCents"] == 0
    assert body["feeAmountCents"] == 0 and body["totalAmountCents"] == 0


def test_create_rejects_free_with_price_and_paid_below_minimum_422_per_field():
    token, _ = _register()
    free_priced = _create_event(token, modality="FREE", basePriceCents=100)
    assert free_priced.status_code == 422
    assert "basePriceCents" in free_priced.json()["errors"]

    paid_cheap = _create_event(token, modality="PAID", basePriceCents=49)
    assert paid_cheap.status_code == 422
    assert "basePriceCents" in paid_cheap.json()["errors"]
    assert paid_cheap.json()["code"] == "VALIDATION_ERROR"


def test_create_rejects_past_cutoff_and_cutoff_after_start_422():
    token, _ = _register()
    now = _now()
    past = _create_event(token, cutoffAt=_iso(now - timedelta(minutes=1)))
    assert past.status_code == 422
    assert "cutoffAt" in past.json()["errors"]

    after = _create_event(
        token,
        startsAt=_iso(now + timedelta(days=2)),
        cutoffAt=_iso(now + timedelta(days=3)),
    )
    assert after.status_code == 422
    assert "cutoffAt" in after.json()["errors"]


def test_create_rejects_invalid_capacity_and_text_lengths_422():
    token, _ = _register()
    response = _create_event(token, title="ab", capacity=0, location="x")
    assert response.status_code == 422
    assert set(response.json()["errors"]) >= {"title", "capacity", "location"}


def test_create_without_auth_returns_401():
    assert client.post("/api/v1/events", json=_event_payload()).status_code == 401


# ------------------------------------------------------- listado y detalle


def test_list_recalculates_cutoff_closed_by_current_time_without_touching():
    token, _ = _register()
    created = _create_event(token).json()
    assert created["status"] == "OPEN"

    # El tiempo pasa: el corte ya se cumplió en la fila, sin ningún toque.
    _set_cutoff_in_db(created["id"], _now() - timedelta(minutes=1))

    listed = client.get("/api/v1/events", headers=_headers(token))
    assert listed.status_code == 200
    mine = [event for event in listed.json() if event["id"] == created["id"]]
    assert mine and mine[0]["status"] == "CUTOFF_CLOSED"

    detail = client.get(f"/api/v1/events/{created['id']}", headers=_headers(token))
    assert detail.status_code == 200
    assert detail.json()["status"] == "CUTOFF_CLOSED"
    assert detail.json()["remainingCapacity"] == 50


def test_get_unknown_event_returns_404():
    token, _ = _register()
    response = client.get(f"/api/v1/events/{uuid.uuid4()}", headers=_headers(token))
    assert response.status_code == 404


# ------------------------------------------------------------- ajuste corte


def test_patch_cutoff_at_exact_24h_boundary_is_accepted_and_keeps_original():
    token, _ = _register()
    created = _create_event(token).json()
    original = datetime.fromisoformat(created["originalCutoffAt"].replace("Z", "+00:00"))

    response = client.patch(
        f"/api/v1/events/{created['id']}/cutoff",
        json={"cutoffAt": _iso(original + timedelta(hours=24))},
        headers=_headers(token),
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["originalCutoffAt"] == created["originalCutoffAt"]
    assert body["cutoffAt"] == _iso(original + timedelta(hours=24))


def test_patch_cutoff_one_minute_beyond_24h_returns_422_per_field():
    token, _ = _register()
    created = _create_event(token).json()
    original = datetime.fromisoformat(created["originalCutoffAt"].replace("Z", "+00:00"))

    response = client.patch(
        f"/api/v1/events/{created['id']}/cutoff",
        json={"cutoffAt": _iso(original + timedelta(hours=24, minutes=1))},
        headers=_headers(token),
    )
    assert response.status_code == 422
    body = response.json()
    assert body["code"] == "VALIDATION_ERROR"
    assert "cutoffAt" in body["errors"]


def test_patch_cutoff_after_starts_at_returns_422():
    token, _ = _register()
    now = _now()
    created = _create_event(
        token,
        startsAt=_iso(now + timedelta(days=3)),
        cutoffAt=_iso(now + timedelta(days=2, hours=23)),
    ).json()
    # Dentro del margen (±24 h: +1 h) pero posterior al inicio → 422.
    response = client.patch(
        f"/api/v1/events/{created['id']}/cutoff",
        json={"cutoffAt": _iso(now + timedelta(days=3, hours=1))},
        headers=_headers(token),
    )
    assert response.status_code == 422
    assert "cutoffAt" in response.json()["errors"]


def test_patch_cutoff_by_non_creator_returns_403_without_changes():
    token, _ = _register()
    other_token, _ = _register()
    created = _create_event(token).json()

    response = client.patch(
        f"/api/v1/events/{created['id']}/cutoff",
        json={"cutoffAt": created["cutoffAt"]},
        headers=_headers(other_token),
    )
    assert response.status_code == 403
    assert "cutoffAt" not in response.text


def test_patch_cutoff_with_checkins_returns_409():
    token, _ = _register()
    created = _create_event(token).json()
    _insert_ticket(created["id"], _register_attendee(), status="USED", checked_in_at=_now())

    response = client.patch(
        f"/api/v1/events/{created['id']}/cutoff",
        json={"cutoffAt": created["cutoffAt"]},
        headers=_headers(token),
    )
    assert response.status_code == 409


# ------------------------------------------------------------------ padrón


def test_roster_before_cutoff_returns_409_and_at_cutoff_returns_full_roster():
    token, _ = _register()
    now = _now()
    created = _create_event(
        token,
        startsAt=_iso(now + timedelta(days=1)),
        cutoffAt=_iso(now + timedelta(hours=1)),
    ).json()
    email_a, email_b = _register_attendee(), _register_attendee()
    ticket_a = _insert_ticket(created["id"], email_a)

    before = client.get(f"/api/v1/events/{created['id']}/roster", headers=_headers(token))
    assert before.status_code == 409

    # Se adelanta el corte a un instante ya cumplido (dentro del margen ±24 h).
    past_cutoff = _iso(_now() - timedelta(minutes=1))
    patched = client.patch(
        f"/api/v1/events/{created['id']}/cutoff",
        json={"cutoffAt": past_cutoff},
        headers=_headers(token),
    )
    assert patched.status_code == 200, patched.text

    # Un ingreso ya usado entra al padrón tras el cierre (el ajuste ya ocurrió).
    ticket_b = _insert_ticket(created["id"], email_b, status="USED", checked_in_at=_now())

    roster = client.get(f"/api/v1/events/{created['id']}/roster", headers=_headers(token))
    assert roster.status_code == 200, roster.text
    body = roster.json()
    assert body["eventId"] == created["id"]
    assert body["status"] == "CUTOFF_CLOSED"
    assert body["total"] == 2
    by_id = {row["ticketId"]: row for row in body["tickets"]}
    assert set(by_id) == {ticket_a, ticket_b}
    assert by_id[ticket_a]["attendeeEmail"] == email_a
    assert by_id[ticket_a]["status"] == "ISSUED"
    assert by_id[ticket_a]["checkedInAt"] is None
    assert by_id[ticket_a]["qrToken"]
    assert by_id[ticket_b]["status"] == "USED"
    assert by_id[ticket_b]["checkedInAt"].endswith("Z")


def test_roster_by_non_creator_returns_403_without_any_ticket_data():
    token, _ = _register()
    other_token, _ = _register()
    created = _create_event(token).json()
    ticket_id = _insert_ticket(created["id"], _register_attendee())
    _set_cutoff_in_db(created["id"], _now() - timedelta(minutes=1))

    response = client.get(f"/api/v1/events/{created['id']}/roster", headers=_headers(other_token))
    assert response.status_code == 403
    assert ticket_id not in response.text
    assert "qrToken" not in response.text


def test_roster_unknown_event_returns_404():
    token, _ = _register()
    response = client.get(f"/api/v1/events/{uuid.uuid4()}/roster", headers=_headers(token))
    assert response.status_code == 404


def test_events_and_roster_require_authentication():
    token, _ = _register()
    created = _create_event(token).json()
    assert client.get("/api/v1/events").status_code == 401
    assert client.get(f"/api/v1/events/{created['id']}").status_code == 401
    assert client.get(f"/api/v1/events/{created['id']}/roster").status_code == 401
    assert (
        client.patch(
            f"/api/v1/events/{created['id']}/cutoff", json={"cutoffAt": created["cutoffAt"]}
        ).status_code
        == 401
    )
