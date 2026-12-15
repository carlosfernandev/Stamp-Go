"""Initial StampGo PostgreSQL 16 schema with declarative domain invariants.

Revision ID: 0001_initial_schema
Revises:
Create Date: 2026-12-14
"""
from __future__ import annotations

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision: str = "0001_initial_schema"
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "users",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("full_name", sa.String(length=120), nullable=False),
        sa.Column("email", sa.String(length=255), nullable=False),
        sa.Column("password_hash", sa.String(length=255), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("email", name="uq_users_email"),
    )

    op.create_table(
        "events",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("creator_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("title", sa.String(length=160), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("location", sa.String(length=200), nullable=False),
        sa.Column("modality", sa.String(length=16), nullable=False),
        sa.Column("base_price_cents", sa.Integer(), nullable=False),
        sa.Column("capacity", sa.Integer(), nullable=False),
        sa.Column(
            "issued_count", sa.Integer(), server_default="0", nullable=False
        ),
        sa.Column("starts_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("original_cutoff_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("cutoff_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "status", sa.String(length=32), server_default="OPEN", nullable=False
        ),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint("modality IN ('FREE', 'PAID')", name="ck_events_modality"),
        sa.CheckConstraint(
            "(modality = 'FREE' AND base_price_cents = 0) "
            "OR (modality = 'PAID' AND base_price_cents >= 50)",
            name="ck_events_modality_price",
        ),
        sa.CheckConstraint(
            "capacity >= 1 AND issued_count >= 0 AND issued_count <= capacity",
            name="ck_events_capacity_bounds",
        ),
        sa.CheckConstraint(
            "cutoff_at <= starts_at", name="ck_events_cutoff_before_start"
        ),
        sa.CheckConstraint(
            "ABS(EXTRACT(EPOCH FROM (cutoff_at - original_cutoff_at))) <= 86400",
            name="ck_events_cutoff_24h_window",
        ),
        sa.ForeignKeyConstraint(["creator_id"], ["users.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_events_creator_id", "events", ["creator_id"])

    op.create_table(
        "simulated_payments",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("event_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("attendee_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("base_price_cents", sa.Integer(), nullable=False),
        sa.Column("fee_amount_cents", sa.Integer(), nullable=False),
        sa.Column("total_amount_cents", sa.Integer(), nullable=False),
        sa.Column("card_brand", sa.String(length=32), nullable=False),
        sa.Column("card_last4_test", sa.String(length=4), nullable=False),
        sa.Column("status", sa.String(length=32), nullable=False),
        sa.Column("rejection_reason", sa.String(length=255), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint(
            "base_price_cents >= 0", name="ck_sim_payments_base_nonneg"
        ),
        sa.CheckConstraint(
            "fee_amount_cents = ((base_price_cents * 8 + 50) / 100)",
            name="ck_sim_payments_fee_8pct",
        ),
        sa.CheckConstraint(
            "total_amount_cents = base_price_cents + fee_amount_cents",
            name="ck_sim_payments_total_sum",
        ),
        sa.ForeignKeyConstraint(["attendee_id"], ["users.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["event_id"], ["events.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        "ix_simulated_payments_event_attendee",
        "simulated_payments",
        ["event_id", "attendee_id"],
    )

    op.create_table(
        "tickets",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("event_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("attendee_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("payment_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("qr_token", sa.String(length=128), nullable=False),
        sa.Column("short_code", sa.String(length=32), nullable=False),
        sa.Column(
            "status", sa.String(length=16), server_default="ISSUED", nullable=False
        ),
        sa.Column(
            "issued_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("checked_in_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("synced_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("status IN ('ISSUED', 'USED')", name="ck_tickets_status"),
        sa.ForeignKeyConstraint(["attendee_id"], ["users.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["event_id"], ["events.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(
            ["payment_id"], ["simulated_payments.id"], ondelete="RESTRICT"
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "event_id", "attendee_id", name="uq_tickets_event_attendee"
        ),
        sa.UniqueConstraint("qr_token", name="uq_tickets_qr_token"),
    )
    op.create_index("ix_tickets_attendee_id", "tickets", ["attendee_id"])

    op.create_table(
        "checkin_sync_ops",
        sa.Column("operation_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("event_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("ticket_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("checked_in_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "received_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(["event_id"], ["events.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["ticket_id"], ["tickets.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("operation_id"),
    )
    op.create_index("ix_checkin_sync_ops_event_id", "checkin_sync_ops", ["event_id"])


def downgrade() -> None:
    op.drop_index("ix_checkin_sync_ops_event_id", table_name="checkin_sync_ops")
    op.drop_table("checkin_sync_ops")
    op.drop_index("ix_tickets_attendee_id", table_name="tickets")
    op.drop_table("tickets")
    op.drop_index(
        "ix_simulated_payments_event_attendee", table_name="simulated_payments"
    )
    op.drop_table("simulated_payments")
    op.drop_index("ix_events_creator_id", table_name="events")
    op.drop_table("events")
    op.drop_table("users")
