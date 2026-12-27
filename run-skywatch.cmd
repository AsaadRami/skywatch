@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $url='http://127.0.0.1:3001/health'; try {$health=Invoke-RestMethod $url -TimeoutSec 2} catch {$proxy=Start-Process node.exe -ArgumentList 'tools/local_proxy/server.js' -WindowStyle Hidden -PassThru; Start-Sleep -Seconds 2; $health=Invoke-RestMethod $url -TimeoutSec 3}; if($health.service -ne 'skywatch-opensky-proxy-local'){throw 'Port 3001 is occupied by another service'}"
if errorlevel 1 goto failed
powershell.exe -NoProfile -Command "try {if((Invoke-WebRequest -UseBasicParsing http://localhost:8765/ -TimeoutSec 2).Content -match 'skywatch'){exit 0}}catch{};exit 1"
if not errorlevel 1 (
  start "" http://localhost:8765/
  exit /b 0
)
call flutter run -d chrome --web-hostname=localhost --web-port=8765
if not errorlevel 1 exit /b 0
echo Chrome debugging failed. Open http://localhost:8765/ once the server starts.
call flutter run -d web-server --web-hostname=localhost --web-port=8765
if not errorlevel 1 exit /b 0
:failed
pause
exit /b 1
