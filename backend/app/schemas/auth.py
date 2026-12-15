"""Esquemas de entrada de autenticación (STG-04).

Reglas de la fuente dueña (catálogo de validación): `fullName` 2..80 con
trim y letras Unicode/espacios/apóstrofo/guion, `email` <= 120 normalizado
a minúsculas y `password` 8..72. Toda violación responde 422 por campo
mediante el sobre único de STG-03.
"""

from __future__ import annotations

import re

from pydantic import BaseModel, ConfigDict, Field, field_validator

_EMAIL_RE = re.compile(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$"
)


def _validate_full_name(value: str) -> str:
    normalized = " ".join(value.strip().split())
    if not 2 <= len(normalized) <= 80:
        raise ValueError("El nombre completo debe tener entre 2 y 80 caracteres.")
    if any(not (char.isalpha() or char in " '-") for char in normalized):
        raise ValueError(
            "El nombre completo solo puede contener letras, espacios, apóstrofo o guion."
        )
    return normalized


def _validate_email(value: str) -> str:
    normalized = value.strip().lower()
    if len(normalized) > 120 or not _EMAIL_RE.match(normalized):
        raise ValueError("El correo electrónico no tiene un formato válido.")
    return normalized


class RegisterRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    full_name: str = Field(alias="fullName")
    email: str
    password: str = Field(min_length=8, max_length=72)

    @field_validator("full_name", mode="before")
    @classmethod
    def check_full_name(cls, value: object) -> object:
        return _validate_full_name(value) if isinstance(value, str) else value

    @field_validator("email", mode="before")
    @classmethod
    def check_email(cls, value: object) -> object:
        return _validate_email(value) if isinstance(value, str) else value


class LoginRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    email: str
    password: str = Field(min_length=8, max_length=72)

    @field_validator("email", mode="before")
    @classmethod
    def check_email(cls, value: object) -> object:
        return _validate_email(value) if isinstance(value, str) else value
