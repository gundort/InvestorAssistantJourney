@echo off
setlocal
cd /d "%~dp0backend"
if not exist .venv (
  where py >nul 2>nul && (py -3 -m venv .venv) || (python -m venv .venv)
)
if not exist .venv\Scripts\activate.bat (
  echo Python 3.10 or newer is needed. Install it from https://www.python.org/downloads/ and tick "Add Python to PATH".
  pause
  exit /b 1
)
call .venv\Scripts\activate.bat
python -m pip install -q -r requirements.txt
python -c "import socket,sys; s=socket.socket(); sys.exit(0 if s.connect_ex(('127.0.0.1',8000))==0 else 1)"
if not errorlevel 1 (
  echo Port 8000 is already in use. An older copy is probably still running. Close its window, then run this again.
  pause
  exit /b 1
)
echo.
echo Investor Journey Assistant is starting. Open http://127.0.0.1:8000 in your browser.
echo Keep this window open. Press Ctrl+C to stop.
python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
pause
