@echo off
title Kiga Ice-cream POS Server
cd /d "%~dp0"

echo ========================================================
echo   Kiga Ice-cream - Local Cafe POS ^& QR Ordering
echo ========================================================
echo.

where node >nul 2>&1
if errorlevel 1 goto no_node

if not exist "node_modules\express" (
  echo First-time setup: installing runtime packages (~10 seconds)...
  call npm install --omit=dev --no-audit --no-fund
  if errorlevel 1 goto install_fail
)

echo.
echo Starting Kiga Ice-cream POS on http://localhost:3001
echo Default Staff PIN: 1234 (change inside Settings)
echo Keep this window open while using the POS.
echo.

start http://localhost:3001
call node server/index.js
echo.
echo Server stopped.
pause
exit /b 0

:no_node
echo [!] Node.js is not installed. Download Node.js 24 LTS from https://nodejs.org
pause
exit /b 1

:install_fail
echo [!] Package installation failed. Check internet and try again.
pause
exit /b 1
