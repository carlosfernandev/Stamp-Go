from __future__ import annotations

import uuid
from datetime import datetime

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Integer,
    String,
    Text,
    UniqueConstraint,
    func,
)
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class User(Base):
    """Registered StampGo user (organizer and/or attendee)."""

    __tablename__ = "users"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    email: Mapped[str] = mapped_column(String(255), nullable=False, unique=True)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )

    created_events: Mapped[list[Event]] = relationship(
        back_populates="creator", cascade="all, delete-orphan"
    )
    tickets: Mapped[list[Ticket]] = relationship(
        back_populates="attendee", cascade="all, delete-orphan"
    )
    simulated_payments: Mapped[list[SimulatedPayment]] = relationship(
        back_populates="attendee", cascade="all, delete-orphan"
    )


class Event(Base):
    """Event managed by an organizer with cutoff and capacity invariants."""

    __tablename__ = "events"
    __table_args__ = (
        CheckConstraint("modality IN ('FREE', 'PAID')", name="ck_events_modality"),
        CheckConstraint(
            "(modality = 'FREE' AND base_price_cents = 0) "
            "OR (modality = 'PAID' AND base_price_cents >= 50)",
            name="ck_events_modality_price",
        ),
        CheckConstraint(
            "capacity >= 1 AND issued_count >= 0 AND issued_count <= capacity",
            name="ck_events_capacity_bounds",
        ),
        CheckConstraint("cutoff_at <= starts_at", name="ck_events_cutoff_before_start"),
        CheckConstraint(
            "ABS(EXTRACT(EPOCH FROM (cutoff_at - original_cutoff_at))) <= 86400",
            name="ck_events_cutoff_24h_window",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    creator_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    location: Mapped[str] = mapped_column(String(200), nullable=False)
    modality: Mapped[str] = mapped_column(String(16), nullable=False)
    base_price_cents: Mapped[int] = mapped_column(Integer, nullable=False)
    capacity: Mapped[int] = mapped_column(Integer, nullable=False)
    issued_count: Mapped[int] = mapped_column(Integer, nullable=False, server_default="0")
    starts_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    original_cutoff_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    cutoff_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    status: Mapped[str] = mapped_column(
        String(32), nullable=False, server_default="OPEN"
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now(),
    )

    creator: Mapped[User] = relationship(back_populates="created_events")
    tickets: Mapped[list[Ticket]] = relationship(
        back_populates="event", cascade="all, delete-orphan"
    )
    simulated_payments: Mapped[list[SimulatedPayment]] = relationship(
        back_populates="event", cascade="all, delete-orphan"
    )
    checkin_sync_ops: Mapped[list[CheckinSyncOp]] = relationship(
        back_populates="event", cascade="all, delete-orphan"
    )


class SimulatedPayment(Base):
    """Symbolic payment attempt in integer cents (+8% fee, no PAN/CVV stored)."""

    __tablename__ = "simulated_payments"
    __table_args__ = (
        CheckConstraint("base_price_cents >= 0", name="ck_sim_payments_base_nonneg"),
        CheckConstraint(
            "fee_amount_cents = ((base_price_cents * 8 + 50) / 100)",
            name="ck_sim_payments_fee_8pct",
        ),
        CheckConstraint(
            "total_amount_cents = base_price_cents + fee_amount_cents",
            name="ck_sim_payments_total_sum",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    event_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("events.id", ondelete="RESTRICT"), nullable=False
    )
    attendee_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    base_price_cents: Mapped[int] = mapped_column(Integer, nullable=False)
    fee_amount_cents: Mapped[int] = mapped_column(Integer, nullable=False)
    total_amount_cents: Mapped[int] = mapped_column(Integer, nullable=False)
    card_brand: Mapped[str] = mapped_column(String(32), nullable=False)
    card_last4_test: Mapped[str] = mapped_column(String(4), nullable=False)
    status: Mapped[str] = mapped_column(String(32), nullable=False)
    rejection_reason: Mapped[str | None] = mapped_column(String(255), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )

    event: Mapped[Event] = relationship(back_populates="simulated_payments")
    attendee: Mapped[User] = relationship(back_populates="simulated_payments")
    ticket: Mapped[Ticket | None] = relationship(back_populates="payment", uselist=False)


class Ticket(Base):
    """Issued QR ticket (unique per attendee/event and unique 256-bit qr_token)."""

    __tablename__ = "tickets"
    __table_args__ = (
        UniqueConstraint("event_id", "attendee_id", name="uq_tickets_event_attendee"),
        UniqueConstraint("qr_token", name="uq_tickets_qr_token"),
        CheckConstraint("status IN ('ISSUED', 'USED')", name="ck_tickets_status"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    event_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("events.id", ondelete="RESTRICT"), nullable=False
    )
    attendee_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    payment_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("simulated_payments.id", ondelete="RESTRICT"),
        nullable=True,
    )
    qr_token: Mapped[str] = mapped_column(String(128), nullable=False)
    short_code: Mapped[str] = mapped_column(String(32), nullable=False)
    status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default="ISSUED"
    )
    issued_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    checked_in_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    synced_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )

    event: Mapped[Event] = relationship(back_populates="tickets")
    attendee: Mapped[User] = relationship(back_populates="tickets")
    payment: Mapped[SimulatedPayment | None] = relationship(back_populates="ticket")
    checkin_sync_ops: Mapped[list[CheckinSyncOp]] = relationship(
        back_populates="ticket", cascade="all, delete-orphan"
    )


class CheckinSyncOp(Base):
    """Idempotency ledger for offline gate check-in sync operations."""

    __tablename__ = "checkin_sync_ops"

    operation_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True
    )
    event_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("events.id", ondelete="RESTRICT"), nullable=False
    )
    ticket_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("tickets.id", ondelete="RESTRICT"), nullable=False
    )
    checked_in_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    received_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )

    event: Mapped[Event] = relationship(back_populates="checkin_sync_ops")
    ticket: Mapped[Ticket] = relationship(back_populates="checkin_sync_ops")
