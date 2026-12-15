from __future__ import annotations

import os
from datetime import timedelta

os.environ.setdefault(
    "DATABASE_URL", "postgresql+psycopg://stampgo_user:test@stampgo-db:5432/stampgo_db"
)
os.environ.setdefault("JWT_SECRET_KEY", "test-only-secret-key-for-stg03-32bytes!!")

import jwt
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from pydantic import BaseModel, Field
from sqlalchemy.exc import SQLAlchemyError

from app.core.config import Settings, get_settings
from app.core.errors import install_exception_handlers
from app.core.observability import REDACTED, log_event, sanitize
from app.core.security import create_access_token, decode_access_token, hash_password, verify_password


@pytest.fixture(autouse=True)
def _clear_settings_cache():
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


# --- Configuración por entorno (arranque detenido sin secreto) ---


def test_settings_missing_secret_fails_fast():
    with pytest.raises(RuntimeError, match="JWT_SECRET_KEY"):
        Settings.from_env({"DATABASE_URL": "postgresql+psycopg://u:p@h/db"})


def test_settings_defaults_hs256_and_72_hours():
    settings = Settings.from_env(
        {
            "DATABASE_URL": "postgresql+psycopg://u:p@h/db",
            "JWT_SECRET_KEY": "some-secret",
        }
    )
    assert settings.jwt_algorithm == "HS256"
    assert settings.jwt_expire_hours == 72


# --- Contraseñas bcrypt y JWT HS256 ---


def test_password_hash_is_not_plaintext_and_verifies():
    hashed = hash_password("correct horse battery staple")
    assert hashed != "correct horse battery staple"
    assert verify_password("correct horse battery staple", hashed)
    assert not verify_password("wrong password", hashed)


def test_password_hash_uses_random_salt():
    assert hash_password("same-password") != hash_password("same-password")


def test_access_token_roundtrip_subject_email_and_expiry():
    token = create_access_token("user-123", email="paulo@stampgo.test")
    payload = decode_access_token(token)
    assert payload["sub"] == "user-123"
    assert payload["email"] == "paulo@stampgo.test"
    assert payload["exp"] - payload["iat"] == 72 * 3600


def test_expired_and_tampered_tokens_are_rejected():
    expired = create_access_token("user-123", expires_delta=timedelta(seconds=-1))
    with pytest.raises(jwt.PyJWTError):
        decode_access_token(expired)
    with pytest.raises(jwt.PyJWTError):
        decode_access_token("not-a-token")


# --- Sobre único HTTP 422 por campo (SAD/03 Ejemplo 3) ---


class _ProbeIn(BaseModel):
    email: str = Field(min_length=3)
    password: str = Field(min_length=8)
    cutoffAt: str = Field(min_length=10)


def _probe_client() -> TestClient:
    probe = FastAPI()
    install_exception_handlers(probe)

    @probe.post("/probe")
    def _probe(payload: _ProbeIn):
        return {"ok": True}

    return TestClient(probe, raise_server_exceptions=False)


def test_validation_error_envelope_per_field_without_leaking_input():
    response = _probe_client().post(
        "/probe", json={"email": "x", "password": "s3cr", "cutoffAt": "nope"}
    )
    assert response.status_code == 422
    body = response.json()
    assert body["code"] == "VALIDATION_ERROR"
    assert body["message"] == "Uno o más campos no cumplen las reglas del contrato."
    assert set(body["errors"]) == {"email", "password", "cutoffAt"}
    assert "s3cr" not in response.text


# --- Sanitización de logs (RNF10) ---


def test_sanitize_redacts_sensitive_fields():
    cleaned = sanitize(
        {
            "event": "SESSION_STARTED",
            "password": "plain-secret",
            "Authorization": "Bearer abc",
            "access_token": "abc",
            "qrToken": "v1.eyJ...full-token",
            "testCardNumber": "4111111111111111",
            "testCvv": "123",
            "userId": "user-123",
        }
    )
    for key in ("password", "Authorization", "access_token", "qrToken", "testCardNumber", "testCvv"):
        assert cleaned[key] == REDACTED
    assert cleaned["event"] == "SESSION_STARTED"
    assert cleaned["userId"] == "user-123"


def test_log_event_never_emits_secrets(caplog):
    import logging

    logger = logging.getLogger("stampgo-api")
    logger.setLevel(logging.INFO)
    previous_propagate = logger.propagate
    # La app configura este logger con propagate=False; se habilita solo
    # durante la prueba para que caplog (handler raíz) pueda capturar.
    logger.propagate = True
    try:
        with caplog.at_level(logging.INFO, logger="stampgo-api"):
            log_event(logger, "SESSION_STARTED", password="plain-secret", userId="u1")
    finally:
        logger.propagate = previous_propagate
    assert "plain-secret" not in caplog.text
    assert REDACTED in caplog.text


# --- Health y wiring en la app real ---


class _FakeConnection:
    def execute(self, _statement):
        return None

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False


class _FakeEngine:
    def __init__(self, *, fail: bool = False):
        self.fail = fail

    def connect(self):
        if self.fail:
            raise SQLAlchemyError("boom", None, None)
        return _FakeConnection()


def test_health_200_when_database_responds(monkeypatch):
    import app.main as main

    monkeypatch.setattr(main, "engine", _FakeEngine())
    response = TestClient(main.app).get("/api/v1/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": "ok"}
    assert response.headers.get("X-Request-ID")


def test_health_503_when_database_unavailable(monkeypatch):
    import app.main as main

    monkeypatch.setattr(main, "engine", _FakeEngine(fail=True))
    response = TestClient(main.app).get("/api/v1/health")
    assert response.status_code == 503


def test_real_app_registers_validation_handler():
    from fastapi.exceptions import RequestValidationError

    import app.main as main

    assert RequestValidationError in main.app.exception_handlers
