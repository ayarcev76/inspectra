#!/bin/sh
set -e

echo "=== Inspectra Backend Starting ==="
echo "Starting uvicorn (single process)..."

exec uvicorn src.main:app --host 0.0.0.0 --port 8000 --log-level info
