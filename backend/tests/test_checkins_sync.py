"""STG-07: sincronización idempotente de check-ins offline.

Cuentas, eventos y tickets reales se crean por contrato HTTP
(register → events → tickets/free); ninguna fila se siembra por ORM.
"""

from __future__ import annotations

import uuid
from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from app.db.models import CheckinSyncOp, Ticket
from app.db.session import SessionLocal
from app.main import app

client = TestClient(app)


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _iso(value: datetime) -> str:
    return value.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _register() -> tuple[str, str]:
    email = f"user_{uuid.uuid4().hex[:10]}@stampgo.test"
    response = client.post(
        "/api/v1/auth/register",
        json={"fullName": "Demo User", "email": email, "password": "stampgo123"},
    )
    assert response.status_code == 201, response.text
    body = response.json()
    return body["session"]["accessToken"], body["user"]["userId"]


def _headers(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def _free_event(token: str) -> dict:
    now = _now()
    response = client.post(
        "/api/v1/events",
        json={
            "title": "Festival Indie",
            "description": "Concierto",
            "location": "Quito",
            "modality": "FREE",
            "basePriceCents": 0,
            "capacity": 10,
            "startsAt": _iso(now + timedelta(days=5)),
            "cutoffAt": _iso(now + timedelta(days=3)),
        },
        headers=_headers(token),
    )
    assert response.status_code == 201, response.text
    return response.json()


def _issue_ticket(creator_token: str, event_id: str) -> dict:
    attendee, _ = _register()
    response = client.post(
        f"/api/v1/events/{event_id}/tickets/free", headers=_headers(attendee)
    )
    assert response.status_code == 201, response.text
    return response.json()["ticket"]


def _record(ticket: dict, operation_id: str | None = None, **overrides: object) -> dict:
    record = {
        "operationId": operation_id or str(uuid.uuid4()),
        "ticketId": ticket["ticketId"],
        "qrToken": ticket["qrPayload"]["qrToken"],
        "checkedInAt": "2026-12-20T21:14:03Z",
    }
    record.update(overrides)
    return record


def _sync(token: str, event_id: str, records: list[dict]):
    return client.post(
        f"/api/v1/events/{event_id}/checkins/sync",
        json={
            "clientSyncedAttemptAt": "2026-12-20T23:45:10Z",
            "records": records,
        },
        headers=_headers(token),
    )


def _ticket_row(ticket_id: str) -> Ticket:
    db = SessionLocal()
    try:
        row = db.get(Ticket, uuid.UUID(ticket_id))
        assert row is not None
        db.expunge(row)
        return row
    finally:
        db.close()


def _setup_two_tickets():
    creator, _ = _register()
    event = _free_event(creator)
    ticket_a = _issue_ticket(creator, event["id"])
    ticket_b = _issue_ticket(creator, event["id"])
    return creator, event, ticket_a, ticket_b


def test_sync_applies_batch_and_preserves_original_checkin_times():
    creator, event, ticket_a, ticket_b = _setup_two_tickets()
    records = [
        _record(ticket_a, checkedInAt="2026-12-20T21:14:03Z"),
        _record(ticket_b, checkedInAt="2026-12-20T21:20:00Z"),
    ]

    response = _sync(creator, event["id"], records)
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["eventId"] == event["id"]
    assert body["serverSyncedAt"].endswith("Z")
    assert body["appliedOperationIds"] == [r["operationId"] for r in records]
    assert body["alreadyProcessedOperationIds"] == []
    assert body["rejectedRecords"] == []

    stored_a = _ticket_row(ticket_a["ticketId"])
    assert stored_a.status == "USED"
    assert _iso(stored_a.checked_in_at) == "2026-12-20T21:14:03Z"
    assert _ticket_row(ticket_b["ticketId"]).status == "USED"

    db = SessionLocal()
    try:
        ops = db.query(CheckinSyncOp).filter_by(event_id=uuid.UUID(event["id"])).all()
        assert len(ops) == 2
    finally:
        db.close()


def test_replaying_same_batch_is_idempotent_and_keeps_first_times():
    creator, event, ticket_a, ticket_b = _setup_two_tickets()
    records = [_record(ticket_a), _record(ticket_b)]
    assert _sync(creator, event["id"], records).status_code == 200

    # Reenviar N veces = enviar una vez (P07): todo ya procesado, sin cambios.
    replay = _sync(creator, event["id"], records)
    assert replay.status_code == 200, replay.text
    body = replay.json()
    assert body["appliedOperationIds"] == []
    assert body["alreadyProcessedOperationIds"] == [r["operationId"] for r in records]
    assert _iso(_ticket_row(ticket_a["ticketId"]).checked_in_at) == "2026-12-20T21:14:03Z"

    db = SessionLocal()
    try:
        assert db.query(CheckinSyncOp).filter_by(event_id=uuid.UUID(event["id"])).count() == 2
    finally:
        db.close()


def test_mixed_batch_rejects_invalid_records_without_blocking_valid():
    creator, event, ticket_a, ticket_b = _setup_two_tickets()
    other_event = _free_event(creator)
    foreign_ticket = _issue_ticket(creator, other_event["id"])

    valid = _record(ticket_a)
    wrong_token = _record(ticket_b, qrToken="token-incorrecto")
    foreign = _record(foreign_ticket)
    bad_time = _record(ticket_b, checkedInAt="ayer-a-las-9")
    unknown = _record(
        {"ticketId": str(uuid.uuid4()), "qrPayload": {"qrToken": "x"}}
    )

    response = _sync(creator, event["id"], [valid, wrong_token, foreign, bad_time, unknown])
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["appliedOperationIds"] == [valid["operationId"]]
    reasons = {r["operationId"]: r["reason"] for r in body["rejectedRecords"]}
    assert reasons[wrong_token["operationId"]] == "QR_TOKEN_MISMATCH"
    assert reasons[foreign["operationId"]] == "TICKET_NOT_FOUND"
    assert reasons[bad_time["operationId"]] == "INVALID_CHECKED_IN_AT"
    assert reasons[unknown["operationId"]] == "TICKET_NOT_FOUND"

    assert _ticket_row(ticket_a["ticketId"]).status == "USED"
    assert _ticket_row(ticket_b["ticketId"]).status == "ISSUED"
    assert _ticket_row(foreign_ticket["ticketId"]).status == "ISSUED"
    assert wrong_token["qrToken"] not in response.text


def test_second_operation_for_same_ticket_is_rejected_first_time_wins():
    creator, event, ticket_a, _ = _setup_two_tickets()
    first = _record(ticket_a, checkedInAt="2026-12-20T21:14:03Z")
    assert _sync(creator, event["id"], [first]).json()["appliedOperationIds"]

    second = _record(ticket_a, checkedInAt="2026-12-20T22:00:00Z")
    body = _sync(creator, event["id"], [second]).json()
    assert body["appliedOperationIds"] == []
    assert body["rejectedRecords"][0]["reason"] == "TICKET_ALREADY_USED"
    assert body["rejectedRecords"][0]["checkedInAt"] == "2026-12-20T21:14:03Z"
    assert _iso(_ticket_row(ticket_a["ticketId"]).checked_in_at) == "2026-12-20T21:14:03Z"


def test_duplicate_operation_within_same_batch_applies_once():
    creator, event, ticket_a, ticket_b = _setup_two_tickets()
    record = _record(ticket_a)
    duplicate = _record(ticket_b, operation_id=record["operationId"])

    body = _sync(creator, event["id"], [record, duplicate]).json()
    assert body["appliedOperationIds"] == [record["operationId"]]
    assert body["alreadyProcessedOperationIds"] == []
    assert body["rejectedRecords"][0]["reason"] == "OPERATION_ID_CONFLICT"
    assert _ticket_row(ticket_b["ticketId"]).status == "ISSUED"


def test_non_creator_sync_returns_403_without_any_mutation():
    creator, event, ticket_a, _ = _setup_two_tickets()
    outsider, _ = _register()

    response = _sync(outsider, event["id"], [_record(ticket_a)])
    assert response.status_code == 403
    assert _ticket_row(ticket_a["ticketId"]).status == "ISSUED"


def test_malformed_batch_returns_422_per_field():
    creator, event, _, _ = _setup_two_tickets()

    missing_token = client.post(
        f"/api/v1/events/{event['id']}/checkins/sync",
        json={"records": [{"operationId": str(uuid.uuid4())}]},
        headers=_headers(creator),
    )
    assert missing_token.status_code == 422
    assert missing_token.json()["code"] == "VALIDATION_ERROR"
    error_fields = set(missing_token.json()["errors"])
    assert any(field.endswith("ticketId") for field in error_fields)
    assert any(field.endswith("qrToken") for field in error_fields)
    assert any(field.endswith("checkedInAt") for field in error_fields)

    empty = _sync(creator, event["id"], [])
    assert empty.status_code == 422


def test_unknown_event_404_and_unauthenticated_401():
    creator, event, ticket_a, _ = _setup_two_tickets()
    assert _sync(creator, str(uuid.uuid4()), [_record(ticket_a)]).status_code == 404
    unauthenticated = client.post(
        f"/api/v1/events/{event['id']}/checkins/sync",
        json={"records": [_record(ticket_a)]},
    )
    assert unauthenticated.status_code == 401
