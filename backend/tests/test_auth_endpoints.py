"""STG-04: endpoints reales `/api/v1/auth/*` contra PostgreSQL.

Las cuentas se crean siempre a través del flujo de registro (sin siembras
manuales ni mocks), como exige el Definition of Done del ticket.
"""

from __future__ import annotations

import uuid
from datetime import timedelta

from fastapi.testclient import TestClient

from app.core.security import create_access_token, decode_access_token, verify_password
from app.db.models import User
from app.db.session import SessionLocal
from app.main import app

client = TestClient(app)


def _unique_email() -> str:
    return f"paulo_{uuid.uuid4().hex[:10]}@stampgo.test"


def _register(email: str | None = None, password: str = "stampgo123") -> tuple[str, dict]:
    email = email or _unique_email()
    response = client.post(
        "/api/v1/auth/register",
        json={"fullName": "Paulo Demo", "email": email, "password": password},
    )
    return email, response.json() if response.content else {}


def _count_users(email: str) -> int:
    db = SessionLocal()
    try:
        return db.query(User).filter(User.email == email).count()
    finally:
        db.close()


def test_register_returns_201_profile_and_session_without_secrets():
    email = _unique_email()
    response = client.post(
        "/api/v1/auth/register",
        json={
            "fullName": "  Paulo   Demo ",
            "email": f"  {email.upper()}  ",
            "password": "stampgo123",
        },
    )
    assert response.status_code == 201
    body = response.json()
    assert body["user"]["fullName"] == "Paulo Demo"
    assert body["user"]["email"] == email  # normalizado: trim + minúsculas
    assert body["session"]["tokenType"] == "Bearer"
    assert body["session"]["expiresAt"].endswith("Z")
    assert "stampgo123" not in response.text
    assert "password" not in response.text.lower()

    payload = decode_access_token(body["session"]["accessToken"])
    assert payload["sub"] == body["user"]["userId"]
    assert payload["email"] == email

    db = SessionLocal()
    try:
        stored = db.query(User).filter(User.email == email).one()
        assert stored.password_hash != "stampgo123"
        assert stored.password_hash.startswith("$2")
        assert verify_password("stampgo123", stored.password_hash)
    finally:
        db.close()


def test_register_duplicate_email_returns_409_without_duplicating():
    email, first = _register()
    assert first["user"]["email"] == email

    duplicate = client.post(
        "/api/v1/auth/register",
        json={"fullName": "Paulo Demo", "email": email, "password": "otra-clave-9"},
    )
    assert duplicate.status_code == 409
    assert _count_users(email) == 1


def test_login_with_correct_password_returns_200_session():
    email, registered = _register()
    response = client.post(
        "/api/v1/auth/login", json={"email": email, "password": "stampgo123"}
    )
    assert response.status_code == 200
    body = response.json()
    assert body["user"]["userId"] == registered["user"]["userId"]
    assert body["session"]["accessToken"]
    assert "stampgo123" not in response.text


def test_login_with_wrong_password_returns_401_without_session():
    email, _ = _register()
    response = client.post(
        "/api/v1/auth/login", json={"email": email, "password": "wrong-password"}
    )
    assert response.status_code == 401
    assert "accessToken" not in response.text


def test_login_with_unknown_email_returns_401():
    response = client.post(
        "/api/v1/auth/login",
        json={"email": _unique_email(), "password": "stampgo123"},
    )
    assert response.status_code == 401


def test_register_invalid_fields_return_422_per_field_and_create_nothing():
    email = _unique_email()
    response = client.post(
        "/api/v1/auth/register",
        json={"fullName": "P", "email": "no-es-un-correo", "password": "short"},
    )
    assert response.status_code == 422
    body = response.json()
    assert body["code"] == "VALIDATION_ERROR"
    assert set(body["errors"]) == {"fullName", "email", "password"}
    assert "short" not in response.text
    assert _count_users(email) == 0


def test_register_rejects_fullname_with_digits():
    response = client.post(
        "/api/v1/auth/register",
        json={
            "fullName": "Paulo123",
            "email": _unique_email(),
            "password": "stampgo123",
        },
    )
    assert response.status_code == 422
    assert "fullName" in response.json()["errors"]


def test_login_malformed_input_returns_422():
    response = client.post(
        "/api/v1/auth/login", json={"email": "", "password": ""}
    )
    assert response.status_code == 422
    assert set(response.json()["errors"]) == {"email", "password"}


def test_logout_with_valid_token_returns_204():
    _, registered = _register()
    token = registered["session"]["accessToken"]
    response = client.post(
        "/api/v1/auth/logout", headers={"Authorization": f"Bearer {token}"}
    )
    assert response.status_code == 204
    assert response.content == b""


def test_logout_without_or_with_invalid_token_returns_401():
    assert client.post("/api/v1/auth/logout").status_code == 401
    garbage = client.post(
        "/api/v1/auth/logout", headers={"Authorization": "Bearer garbage"}
    )
    assert garbage.status_code == 401


def test_logout_with_expired_token_returns_401():
    _, registered = _register()
    expired = create_access_token(
        registered["user"]["userId"], expires_delta=timedelta(seconds=-1)
    )
    response = client.post(
        "/api/v1/auth/logout", headers={"Authorization": f"Bearer {expired}"}
    )
    assert response.status_code == 401
