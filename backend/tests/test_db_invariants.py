from __future__ import annotations

import uuid
from datetime import datetime, timedelta, timezone

import pytest
from sqlalchemy.exc import IntegrityError

from app.db.models import CheckinSyncOp, Event, SimulatedPayment, Ticket, User
from app.db.session import SessionLocal


@pytest.fixture()
def db():
    """Provide a transactional session that rolls back every test."""
    session = SessionLocal()
    try:
        yield session
    finally:
        session.rollback()
        session.close()


def _make_user(email: str | None = None) -> User:
    suffix = uuid.uuid4().hex[:8]
    return User(
        full_name="Test User",
        email=email or f"user_{suffix}@stampgo.test",
        password_hash="hashed_secret_placeholder",
    )


def _make_event(
    creator_id: uuid.UUID,
    *,
    modality: str = "FREE",
    base_price_cents: int = 0,
    capacity: int = 10,
    issued_count: int = 0,
    starts_at: datetime | None = None,
    original_cutoff_at: datetime | None = None,
    cutoff_at: datetime | None = None,
) -> Event:
    now = datetime.now(timezone.utc)
    start = starts_at or (now + timedelta(days=5))
    orig_cutoff = original_cutoff_at or (start - timedelta(days=2))
    eff_cutoff = cutoff_at or orig_cutoff
    return Event(
        creator_id=creator_id,
        title="StampGo Live",
        description="Test event",
        location="Main Hall",
        modality=modality,
        base_price_cents=base_price_cents,
        capacity=capacity,
        issued_count=issued_count,
        starts_at=start,
        original_cutoff_at=orig_cutoff,
        cutoff_at=eff_cutoff,
    )


def test_unique_user_email(db):
    email = f"dup_{uuid.uuid4().hex[:8]}@stampgo.test"
    db.add(_make_user(email=email))
    db.flush()

    db.add(_make_user(email=email))
    with pytest.raises(IntegrityError):
        db.flush()


@pytest.mark.parametrize(
    "kwargs",
    [
        {"modality": "INVALID", "base_price_cents": 0},
        {"modality": "FREE", "base_price_cents": 100},
        {"modality": "PAID", "base_price_cents": 49},
        {"capacity": 0, "issued_count": 0},
        {"capacity": 5, "issued_count": -1},
        {"capacity": 5, "issued_count": 6},
    ],
)
def test_event_pricing_and_capacity_constraints(db, kwargs):
    creator = _make_user()
    db.add(creator)
    db.flush()

    event = _make_event(creator.id, **kwargs)
    db.add(event)
    with pytest.raises(IntegrityError):
        db.flush()


def test_event_cutoff_constraints(db):
    creator = _make_user()
    db.add(creator)
    db.flush()

    now = datetime.now(timezone.utc)
    starts_at = now + timedelta(days=5)
    orig_cutoff = starts_at - timedelta(days=2)

    # Exact +24h boundary is accepted
    valid_boundary = _make_event(
        creator.id,
        starts_at=starts_at,
        original_cutoff_at=orig_cutoff,
        cutoff_at=orig_cutoff + timedelta(hours=24),
    )
    db.add(valid_boundary)
    db.flush()

    # +24h and 1s violates ±24h window
    too_late_shift = _make_event(
        creator.id,
        starts_at=starts_at,
        original_cutoff_at=orig_cutoff,
        cutoff_at=orig_cutoff + timedelta(hours=24, seconds=1),
    )
    db.add(too_late_shift)
    with pytest.raises(IntegrityError):
        db.flush()
    db.rollback()

    # Re-create creator after rollback and test cutoff_at > starts_at
    creator2 = _make_user()
    db.add(creator2)
    db.flush()
    after_start = _make_event(
        creator2.id,
        starts_at=starts_at,
        original_cutoff_at=starts_at - timedelta(hours=1),
        cutoff_at=starts_at + timedelta(minutes=1),
    )
    db.add(after_start)
    with pytest.raises(IntegrityError):
        db.flush()


def test_simulated_payment_8pct_rounding_constraints(db):
    creator = _make_user()
    attendee = _make_user()
    db.add_all([creator, attendee])
    db.flush()

    event = _make_event(creator.id, modality="PAID", base_price_cents=63)
    db.add(event)
    db.flush()

    # (63 * 8 + 50) // 100 = 554 // 100 = 5 -> total 68
    valid_payment = SimulatedPayment(
        event_id=event.id,
        attendee_id=attendee.id,
        base_price_cents=63,
        fee_amount_cents=5,
        total_amount_cents=68,
        card_brand="VISA_TEST",
        card_last4_test="1111",
        status="APPROVED",
    )
    db.add(valid_payment)
    db.flush()

    bad_fee = SimulatedPayment(
        event_id=event.id,
        attendee_id=attendee.id,
        base_price_cents=63,
        fee_amount_cents=6,
        total_amount_cents=69,
        card_brand="VISA_TEST",
        card_last4_test="1111",
        status="APPROVED",
    )
    db.add(bad_fee)
    with pytest.raises(IntegrityError):
        db.flush()
    db.rollback()

    creator2 = _make_user()
    attendee2 = _make_user()
    db.add_all([creator2, attendee2])
    db.flush()
    event2 = _make_event(creator2.id, modality="PAID", base_price_cents=63)
    db.add(event2)
    db.flush()
    bad_total = SimulatedPayment(
        event_id=event2.id,
        attendee_id=attendee2.id,
        base_price_cents=63,
        fee_amount_cents=5,
        total_amount_cents=69,
        card_brand="VISA_TEST",
        card_last4_test="1111",
        status="APPROVED",
    )
    db.add(bad_total)
    with pytest.raises(IntegrityError):
        db.flush()


def test_ticket_uniqueness_status_and_sync_op_idempotency(db):
    creator = _make_user()
    attendee1 = _make_user()
    attendee2 = _make_user()
    db.add_all([creator, attendee1, attendee2])
    db.flush()

    event = _make_event(creator.id)
    db.add(event)
    db.flush()

    token1 = f"tok_{uuid.uuid4().hex}"
    t1 = Ticket(
        event_id=event.id,
        attendee_id=attendee1.id,
        qr_token=token1,
        short_code="STG-0001",
        status="ISSUED",
    )
    db.add(t1)
    db.flush()

    # Duplicate (event_id, attendee_id)
    dup_attendee = Ticket(
        event_id=event.id,
        attendee_id=attendee1.id,
        qr_token=f"tok_{uuid.uuid4().hex}",
        short_code="STG-0002",
        status="ISSUED",
    )
    db.add(dup_attendee)
    with pytest.raises(IntegrityError):
        db.flush()
    db.rollback()

    # Re-seed for remaining checks
    creator = _make_user()
    attendee1 = _make_user()
    attendee2 = _make_user()
    db.add_all([creator, attendee1, attendee2])
    db.flush()
    event = _make_event(creator.id)
    db.add(event)
    db.flush()
    t1 = Ticket(
        event_id=event.id,
        attendee_id=attendee1.id,
        qr_token=token1,
        short_code="STG-0001",
        status="ISSUED",
    )
    db.add(t1)
    db.flush()

    # Duplicate qr_token
    dup_qr = Ticket(
        event_id=event.id,
        attendee_id=attendee2.id,
        qr_token=token1,
        short_code="STG-0003",
        status="ISSUED",
    )
    db.add(dup_qr)
    with pytest.raises(IntegrityError):
        db.flush()
    db.rollback()

    # Invalid ticket status
    creator_s = _make_user()
    attendee_s = _make_user()
    db.add_all([creator_s, attendee_s])
    db.flush()
    event_s = _make_event(creator_s.id)
    db.add(event_s)
    db.flush()
    bad_status = Ticket(
        event_id=event_s.id,
        attendee_id=attendee_s.id,
        qr_token=f"tok_{uuid.uuid4().hex}",
        short_code="STG-0004",
        status="REVOKED",
    )
    db.add(bad_status)
    with pytest.raises(IntegrityError):
        db.flush()
    db.rollback()

    # Re-seed for checkin_sync_ops PK deduplication
    creator = _make_user()
    attendee1 = _make_user()
    db.add_all([creator, attendee1])
    db.flush()
    event = _make_event(creator.id)
    db.add(event)
    db.flush()
    t1 = Ticket(
        event_id=event.id,
        attendee_id=attendee1.id,
        qr_token=f"tok_{uuid.uuid4().hex}",
        short_code="STG-0001",
        status="USED",
    )
    db.add(t1)
    db.flush()

    op_id = uuid.uuid4()
    now = datetime.now(timezone.utc)
    db.add(
        CheckinSyncOp(
            operation_id=op_id,
            event_id=event.id,
            ticket_id=t1.id,
            checked_in_at=now,
        )
    )
    db.flush()

    db.add(
        CheckinSyncOp(
            operation_id=op_id,
            event_id=event.id,
            ticket_id=t1.id,
            checked_in_at=now,
        )
    )
    with pytest.raises(IntegrityError):
        db.flush()
