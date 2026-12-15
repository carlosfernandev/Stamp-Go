"""Logs estructurados correlacionables y sanitizados (STG-03, RNF10).

Prohibidos en logs: contraseñas, tokens de sesión o QR completos, números de
tarjeta de prueba completos y códigos de seguridad.
"""

from __future__ import annotations

import json
import logging
import uuid
from datetime import datetime, timezone

REDACTED = "***REDACTED***"
_SENSITIVE_MARKERS = (
    "password",
    "authorization",
    "access_token",
    "accesstoken",
    "jwt_secret",
    "secret_key",
    "qrtoken",
    "qr_token",
    "testcardnumber",
    "test_card_number",
    "card_number",
    "cardnumber",
    "testcvv",
    "test_cvv",
    "cvv",
    "token",
)


def _is_sensitive(key: str) -> bool:
    normalized = key.lower().replace("-", "_")
    return any(marker in normalized for marker in _SENSITIVE_MARKERS)


def sanitize(fields: dict) -> dict:
    """Devuelve una copia con los campos sensibles redactados."""
    return {
        key: (REDACTED if _is_sensitive(str(key)) else value)
        for key, value in fields.items()
    }


def configure_logging(level: str = "INFO") -> logging.Logger:
    logger = logging.getLogger("stampgo-api")
    logger.setLevel(level.upper())
    if not logger.handlers:
        handler = logging.StreamHandler()
        handler.setFormatter(logging.Formatter("%(message)s"))
        logger.addHandler(handler)
    logger.propagate = False
    return logger


def log_event(logger: logging.Logger, event: str, **fields: object) -> None:
    payload = {
        "timestamp": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "level": logger.level if logger.level else logging.INFO,
        "event": event,
        **sanitize(fields),
    }
    payload["level"] = logging.getLevelName(payload["level"])
    logger.info(json.dumps(payload, ensure_ascii=False, default=str))


def new_request_id() -> str:
    return str(uuid.uuid4())
