"""Endpoints `/api/v1/auth/*` (STG-04, RF-003/RF-005).

Registro e inicio de sesión reales contra PostgreSQL: la contraseña solo se
persiste como hash bcrypt, el correo ya registrado se rechaza con 409 sin
duplicar la cuenta y el cierre remoto es best-effort (la limpieza local del
móvil ocurre siempre). Ninguna respuesta ni log expone la contraseña ni el
hash (RNF10).
"""

from __future__ import annotations

import logging
from datetime import datetime, timezone

import jwt
from fastapi import APIRouter, Depends, HTTPException, Response, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.observability import log_event
from app.core.security import (
    create_access_token,
    decode_access_token,
    hash_password,
    verify_password,
)
from app.db.models import User
from app.db.session import get_db
from app.schemas.auth import LoginRequest, RegisterRequest

router = APIRouter(prefix="/api/v1/auth", tags=["auth"])
logger = logging.getLogger("stampgo-api")
_bearer = HTTPBearer(auto_error=False)

_INVALID_CREDENTIALS = "Credenciales inválidas"
_SESSION_INVALID = "Credenciales inválidas o sesión expirada"


def _session_payload(user: User) -> dict:
    token = create_access_token(str(user.id), email=user.email)
    expires_at = datetime.fromtimestamp(decode_access_token(token)["exp"], tz=timezone.utc)
    return {
        "user": {
            "userId": str(user.id),
            "fullName": user.full_name,
            "email": user.email,
        },
        "session": {
            "accessToken": token,
            "tokenType": "Bearer",
            "expiresAt": expires_at.strftime("%Y-%m-%dT%H:%M:%SZ"),
        },
    }


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
    db: Session = Depends(get_db),
) -> User:
    if credentials is None:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail=_SESSION_INVALID)
    try:
        payload = decode_access_token(credentials.credentials)
    except jwt.PyJWTError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail=_SESSION_INVALID
        ) from None
    user = db.get(User, payload.get("sub"))
    if user is None:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail=_SESSION_INVALID)
    return user


@router.post("/register", status_code=status.HTTP_201_CREATED)
def register(payload: RegisterRequest, db: Session = Depends(get_db)) -> dict:
    existing = db.query(User).filter(User.email == payload.email).first()
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="El correo electrónico ya está registrado",
        )
    user = User(
        full_name=payload.full_name,
        email=payload.email,
        password_hash=hash_password(payload.password),
    )
    db.add(user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="El correo electrónico ya está registrado",
        ) from None
    db.refresh(user)
    log_event(logger, "AUTH_REGISTERED", user_id=str(user.id))
    return _session_payload(user)


@router.post("/login")
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> dict:
    user = db.query(User).filter(User.email == payload.email).first()
    if user is None or not verify_password(payload.password, user.password_hash):
        log_event(logger, "AUTH_LOGIN_FAILED")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail=_INVALID_CREDENTIALS
        )
    log_event(logger, "AUTH_LOGIN", user_id=str(user.id))
    return _session_payload(user)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout(user: User = Depends(get_current_user)) -> Response:
    # Notificación best-effort: el JWT es stateless y no hay revocación en
    # servidor en este ticket; el cliente siempre limpia lo local (RF-005).
    log_event(logger, "AUTH_LOGOUT", user_id=str(user.id))
    return Response(status_code=status.HTTP_204_NO_CONTENT)
