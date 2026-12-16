"""Esquema del lote de sincronización de check-ins (STG-07, RF-016).

Contrato SAD/03 §3.3 Ejemplo 2: un lote mal formado (sin `records`,
campos ausentes o tipos inválidos) responde 422 por campo con el sobre
único de STG-03. Los registros individualmente inválidos (UUID u hora
mal formados, ticket ajeno, token que no corresponde) no abortan el
lote: se reportan en `rejectedRecords` de la respuesta 200.
"""

from __future__ import annotations

from pydantic import BaseModel, ConfigDict, Field


class CheckinRecordRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    operation_id: str = Field(min_length=1, max_length=64, alias="operationId")
    ticket_id: str = Field(min_length=1, max_length=64, alias="ticketId")
    qr_token: str = Field(min_length=1, max_length=512, alias="qrToken")
    checked_in_at: str = Field(min_length=1, max_length=64, alias="checkedInAt")


class CheckinSyncRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    client_synced_attempt_at: str | None = Field(
        default=None, max_length=64, alias="clientSyncedAttemptAt"
    )
    records: list[CheckinRecordRequest] = Field(min_length=1, max_length=1000)
