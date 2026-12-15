"""Configuración por entorno de la API (STG-03, RNF07).

Sin valores productivos quemados: el secreto de firma es obligatorio y su
ausencia detiene el arranque en lugar de firmar con un defecto inseguro.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from functools import lru_cache


@dataclass(frozen=True)
class Settings:
    database_url: str
    jwt_secret_key: str
    jwt_algorithm: str = "HS256"
    jwt_expire_hours: int = 72
    log_level: str = "INFO"

    @classmethod
    def from_env(cls, env: dict[str, str] | None = None) -> "Settings":
        source = os.environ if env is None else env

        database_url = (source.get("DATABASE_URL") or "").strip()
        if not database_url:
            raise RuntimeError("DATABASE_URL environment variable is required")

        secret = (source.get("JWT_SECRET_KEY") or "").strip()
        if not secret:
            raise RuntimeError("JWT_SECRET_KEY environment variable is required")

        algorithm = (source.get("JWT_ALGORITHM") or "HS256").strip()
        if algorithm != "HS256":
            raise RuntimeError("JWT_ALGORITHM must be HS256")

        raw_hours = (source.get("JWT_ACCESS_TOKEN_EXPIRE_HOURS") or "72").strip()
        try:
            hours = int(raw_hours)
        except ValueError as exc:
            raise RuntimeError("JWT_ACCESS_TOKEN_EXPIRE_HOURS must be an integer") from exc
        if hours <= 0:
            raise RuntimeError("JWT_ACCESS_TOKEN_EXPIRE_HOURS must be positive")

        return cls(
            database_url=database_url,
            jwt_secret_key=secret,
            jwt_algorithm=algorithm,
            jwt_expire_hours=hours,
            log_level=(source.get("LOG_LEVEL") or "INFO").strip().upper(),
        )


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings.from_env()
