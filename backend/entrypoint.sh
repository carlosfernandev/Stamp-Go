#!/bin/sh
set -eu

if [ -z "${DATABASE_URL:-}" ]; then
  echo "ERROR: DATABASE_URL is required." >&2
  exit 1
fi

if [ -z "${JWT_SECRET_KEY:-}" ]; then
  echo "ERROR: JWT_SECRET_KEY is required." >&2
  exit 1
fi

if [ -f "/app/alembic.ini" ]; then
  echo "Running Alembic migrations..."
  alembic upgrade head
fi

exec uvicorn app.main:app --host 0.0.0.0 --port 8000
