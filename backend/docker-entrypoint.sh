#!/bin/sh
set -e

echo "=== Inspectra Backend Starting ==="

# Миграции запускает только процесс API, чтобы worker и beat не делали это
# параллельно с ним.
case "$1" in
  uvicorn*|gunicorn*)
    if [ -n "$DATABASE_URL" ]; then
      echo "Waiting for PostgreSQL..."
      python - <<'PY'
import os
import socket
import time
import urllib.parse

url = os.environ["DATABASE_URL"].replace("+asyncpg", "")
parsed = urllib.parse.urlparse(url)
host = parsed.hostname or "postgres"
port = parsed.port or 5432
deadline = time.time() + 120

while True:
    try:
        with socket.create_connection((host, port), timeout=2):
            print(f"PostgreSQL is reachable at {host}:{port}")
            break
    except OSError:
        if time.time() > deadline:
            raise SystemExit(f"PostgreSQL at {host}:{port} is not reachable")
        time.sleep(2)
PY

      echo "Applying database migrations..."
      alembic upgrade head
      echo "DB revision: $(alembic current 2>/dev/null | tail -n 1)"
    fi
    ;;
esac

echo "Starting: $*"
exec "$@"
