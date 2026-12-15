"""Esquemas de entrada de eventos (STG-05, RF-006/RF-007).

Reglas de la fuente dueña (catálogo de validación): `title` 3..100,
`location` 3..140, `description` 0..1000 (trim, sin caracteres de control
invisibles salvo saltos de línea en `description`), `capacity` entero
estricto 1..50000, montos en centavos enteros (`PAID >= 50`, mínimo SAD/03)
y fechas ISO-8601 con zona horaria. Las reglas cruzadas (modalidad/precio,
corte futuro y `cutoffAt <= startsAt`) se resuelven en el endpoint para
responder 422 por campo exacto; toda violación usa el sobre único de STG-03.
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Literal

from pydantic import (
    AliasChoices,
    BaseModel,
    ConfigDict,
    Field,
    field_validator,
)


def _clean_single_line(value: str, *, field: str, min_len: int, max_len: int) -> str:
    if any(ord(char) < 32 and char not in "\t\n\r" for char in value):
        raise ValueError(f"El campo {field} contiene caracteres de control no permitidos.")
    normalized = " ".join(value.strip().split())
    if not min_len <= len(normalized) <= max_len:
        raise ValueError(
            f"El campo {field} debe tener entre {min_len} y {max_len} caracteres."
        )
    return normalized


def _clean_description(value: str) -> str:
    if any(ord(char) < 32 and char not in "\t\n\r" for char in value):
        raise ValueError("La descripción contiene caracteres de control no permitidos.")
    normalized = value.strip()
    if len(normalized) > 1000:
        raise ValueError("La descripción debe tener como máximo 1000 caracteres.")
    return normalized


def _as_utc(value: object) -> object:
    if isinstance(value, datetime):
        if value.tzinfo is None:
            raise ValueError("La fecha debe incluir zona horaria UTC (sufijo Z).")
        return value.astimezone(timezone.utc)
    return value


class EventCreateRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    title: str
    description: str = Field(default="", max_length=1000)
    location: str
    modality: Literal["FREE", "PAID"]
    base_price_cents: int = Field(default=0, strict=True, ge=0, alias="basePriceCents")
    capacity: int = Field(strict=True, ge=1, le=50000)
    starts_at: datetime = Field(alias="startsAt")
    cutoff_at: datetime = Field(alias="cutoffAt")

    @field_validator("title", mode="before")
    @classmethod
    def check_title(cls, value: object) -> object:
        if isinstance(value, str):
            return _clean_single_line(value, field="title", min_len=3, max_len=100)
        return value

    @field_validator("location", mode="before")
    @classmethod
    def check_location(cls, value: object) -> object:
        if isinstance(value, str):
            return _clean_single_line(value, field="location", min_len=3, max_len=140)
        return value

    @field_validator("description", mode="before")
    @classmethod
    def check_description(cls, value: object) -> object:
        return _clean_description(value) if isinstance(value, str) else value

    @field_validator("starts_at", "cutoff_at", mode="before")
    @classmethod
    def check_dates(cls, value: object) -> object:
        return _as_utc(value)


class CutoffUpdateRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    cutoff_at: datetime = Field(
        validation_alias=AliasChoices("cutoffAt", "newCutoffAt")
    )

    @field_validator("cutoff_at", mode="before")
    @classmethod
    def check_cutoff(cls, value: object) -> object:
        return _as_utc(value)
