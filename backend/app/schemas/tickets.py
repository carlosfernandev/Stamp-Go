"""Esquemas de entrada de emisión de tickets (STG-06, RF-010/RF-011).

El pago es simbólico (RN-17): solo se aceptan los perfiles deterministas
de prueba de SAD/03 §3.4, el número y el CVV nunca se persisten ni se
loguean (como máximo marca de prueba y últimos 4 dígitos) y el total lo
calcula siempre el servidor en centavos enteros (RN-16). Toda violación
responde 422 por campo mediante el sobre único de STG-03.
"""

from __future__ import annotations

import re

from pydantic import BaseModel, ConfigDict, Field, field_validator

# Perfiles deterministas de tarjeta de prueba (SAD/03 §3.4, RN-17).
TEST_CARD_PROFILES: dict[str, dict[str, str]] = {
    "4111111111111111": {"brand": "VISA_TEST", "status": "APPROVED"},
    "5555555555554444": {"brand": "MASTERCARD_TEST", "status": "APPROVED"},
    "4000000000000002": {
        "brand": "VISA_TEST",
        "status": "DECLINED",
        "rejection_reason": "INSUFFICIENT_FUNDS_SIMULATED",
    },
    "4000000000000069": {
        "brand": "VISA_TEST",
        "status": "DECLINED",
        "rejection_reason": "EXPIRED_CARD_SIMULATED",
    },
}

_EXPIRY_RE = re.compile(r"^(0[1-9]|1[0-2])/\d{2}$")
_CVV_RE = re.compile(r"^\d{3,4}$")


class PurchaseRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    test_card_number: str = Field(alias="testCardNumber")
    test_card_holder: str = Field(alias="testCardHolder")
    test_expiry: str = Field(alias="testExpiry")
    test_cvv: str = Field(alias="testCvv")
    expected_total_cents: int = Field(strict=True, ge=0, alias="expectedTotalCents")

    @field_validator("test_card_number", mode="before")
    @classmethod
    def check_card_number(cls, value: object) -> object:
        if isinstance(value, str):
            normalized = value.strip().replace(" ", "").replace("-", "")
            if not normalized.isdigit() or len(normalized) != 16:
                raise ValueError("El número de tarjeta de prueba debe tener 16 dígitos.")
            if normalized not in TEST_CARD_PROFILES:
                # RN-17: ningún número fuera del catálogo de prueba (reales o inventados).
                raise ValueError(
                    "Solo se aceptan los perfiles de tarjeta de prueba documentados."
                )
            return normalized
        return value

    @field_validator("test_card_holder", mode="before")
    @classmethod
    def check_card_holder(cls, value: object) -> object:
        if isinstance(value, str):
            normalized = " ".join(value.strip().split())
            if not 1 <= len(normalized) <= 80:
                raise ValueError("El titular de la tarjeta de prueba es obligatorio (máx. 80).")
            if any(ord(char) < 32 for char in normalized):
                raise ValueError("El titular contiene caracteres de control no permitidos.")
            return normalized
        return value

    @field_validator("test_expiry", mode="before")
    @classmethod
    def check_expiry(cls, value: object) -> object:
        if isinstance(value, str) and not _EXPIRY_RE.match(value.strip()):
            raise ValueError("El vencimiento debe tener formato MM/AA válido.")
        return value.strip() if isinstance(value, str) else value

    @field_validator("test_cvv", mode="before")
    @classmethod
    def check_cvv(cls, value: object) -> object:
        if isinstance(value, str) and not _CVV_RE.match(value.strip()):
            raise ValueError("El código de la tarjeta de prueba debe tener 3 o 4 dígitos.")
        return value.strip() if isinstance(value, str) else value
