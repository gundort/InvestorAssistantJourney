#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/backend"
[ -d .venv ] || python3 -m venv .venv
source .venv/bin/activate
pip install -q -r requirements.txt
if python3 -c "import socket,sys; s=socket.socket(); sys.exit(0 if s.connect_ex(('127.0.0.1',8000))==0 else 1)"; then
  echo "Port 8000 is already in use. An older copy is probably still running. Stop it (Ctrl+C in its window) and run this again."; exit 1
fi
echo "Investor Journey Assistant running at http://127.0.0.1:8000 (use 127.0.0.1, not localhost)"
exec python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
