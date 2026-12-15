"""Sobre único de error de validación HTTP 422 (STG-03, SAD/03 §3.3 Ejemplo 3).

Devuelve un error por campo sin filtrar el valor enviado por el cliente
(que podría ser una contraseña o un número de tarjeta) ni stack traces.
"""

from __future__ import annotations

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

_SKIP_LOCATIONS = {"body", "query", "path", "header", "cookie"}


def _field_name(loc: tuple) -> str:
    parts = [str(part) for part in loc if str(part) not in _SKIP_LOCATIONS]
    return ".".join(parts) if parts else "body"


def validation_exception_handler(
    request: Request, exc: RequestValidationError
) -> JSONResponse:
    errors: dict[str, list[str]] = {}
    for error in exc.errors():
        field = _field_name(tuple(error.get("loc", ())))
        message = str(error.get("msg", "Valor inválido"))
        errors.setdefault(field, []).append(message)
    return JSONResponse(
        status_code=422,
        content={
            "code": "VALIDATION_ERROR",
            "message": "Uno o más campos no cumplen las reglas del contrato.",
            "errors": errors,
        },
    )


def install_exception_handlers(app: FastAPI) -> None:
    app.add_exception_handler(RequestValidationError, validation_exception_handler)
