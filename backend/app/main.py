from fastapi import FastAPI, HTTPException, Request
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app.api.auth import router as auth_router
from app.api.checkins import router as checkins_router
from app.api.events import router as events_router
from app.api.tickets import router as tickets_router
from app.core.config import get_settings
from app.core.errors import install_exception_handlers
from app.core.observability import configure_logging, log_event, new_request_id
from app.db.session import engine

# Arranque detenido y evidente si la configuración por entorno es inválida
# (p. ej. falta JWT_SECRET_KEY): nunca se firma con un valor por defecto.
settings = get_settings()
logger = configure_logging(settings.log_level)

app = FastAPI(title="StampGo API", version="0.1.0")
install_exception_handlers(app)
app.include_router(auth_router)
app.include_router(events_router)
app.include_router(tickets_router)
app.include_router(checkins_router)


@app.middleware("http")
async def request_id_middleware(request: Request, call_next):
    """Correlaciona cada petición con X-Request-ID sin loguear cuerpos ni cabeceras."""
    request_id = request.headers.get("X-Request-ID") or new_request_id()
    request.state.request_id = request_id
    response = await call_next(request)
    response.headers["X-Request-ID"] = request_id
    log_event(
        logger,
        "HTTP_REQUEST",
        request_id=request_id,
        method=request.method,
        path=request.url.path,
        status_code=response.status_code,
    )
    return response


@app.get("/api/v1/health")
def health() -> dict[str, str]:
    """Liveness and database connectivity probe for stampgo-api."""
    try:
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
    except SQLAlchemyError as exc:
        raise HTTPException(status_code=503, detail="Database unavailable") from exc
    return {"status": "ok", "database": "ok"}
