@echo off
echo Starting all backends...

REM === 1. Main Backend (Flask) - Port 5000 ===
start "Main Backend :5000" cmd /k "cd /d "%~dp0backend" && venv\Scripts\activate && python app.py"

REM === 2. Dyslexia Backend (FastAPI) - Port 8000 ===
start "Dyslexia Backend :8000" cmd /k "cd /d "%~dp0dyslexia_backend" && venv\Scripts\activate && python main.py"

REM === 3. Colour Identification Backend (FastAPI) - Port 3000 ===
REM    No venv exists yet — create it on first run, then activate and start
start "Colour ID Backend :3000" cmd /k "cd /d "%~dp0colour_identification_backend" && if not exist venv (python -m venv venv) && venv\Scripts\pip install -q -r requirements.txt && venv\Scripts\activate && python server.py"

REM === 4. Motor Coordination Backend (Flask) - Port 5001 ===
REM    Uses uv (pyproject.toml / uv.lock) — no separate venv needed
start "Motor Coordination Backend :5001" cmd /k "cd /d "%~dp0motor_coordination_backend" && uv run python app.py"

REM === 5. Flutter Frontend ===
start "Flutter Frontend" cmd /k "cd /d "%~dp0frontend" && flutter run"

echo All backends and frontend launched in separate windows.
