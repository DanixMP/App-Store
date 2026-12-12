@echo off
setlocal

set "ROOT=%~dp0"
set "BACKEND_DIR=%ROOT%backend"
set "FRONTEND_DIR=%ROOT%app"
set "BACKEND_PYTHON=%BACKEND_DIR%\.venv\Scripts\python.exe"
set "WEB_PORT=3000"

echo ========================================
echo  Class App Store - Local Development
echo ========================================
echo.

if not exist "%BACKEND_PYTHON%" (
    echo [ERROR] Backend virtual environment was not found.
    echo Run the following command first:
    echo   cd backend
    echo   python -m venv .venv
    echo   .venv\Scripts\pip install -r requirements.txt
    echo.
    pause
    exit /b 1
)

where flutter >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Flutter was not found on PATH.
    echo Install Flutter or add its bin directory to PATH.
    echo.
    pause
    exit /b 1
)

pushd "%BACKEND_DIR%"
"%BACKEND_PYTHON%" -m alembic upgrade head
if errorlevel 1 (
    popd
    echo [ERROR] Could not update the ClassDrop database.
    pause
    exit /b 1
)
popd

echo Starting FastAPI backend on http://127.0.0.1:8000 ...
start "Class App Store API" /D "%BACKEND_DIR%" "%BACKEND_PYTHON%" -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
if errorlevel 1 (
    echo [ERROR] Could not start the backend.
    pause
    exit /b 1
)

echo Starting Flutter web app and opening Chrome on http://localhost:%WEB_PORT% ...
start "ClassDrop - Chrome" /D "%FRONTEND_DIR%" cmd /d /k "flutter run -d chrome --no-web-resources-cdn --web-hostname localhost --web-port %WEB_PORT%"
if errorlevel 1 (
    echo [ERROR] Could not start the Flutter frontend.
    pause
    exit /b 1
)

echo.
echo Both processes were started.
echo   Backend:  http://127.0.0.1:8000/docs
echo   Frontend: http://localhost:%WEB_PORT%
echo Close the two opened terminal windows to stop the services.
echo.
pause
