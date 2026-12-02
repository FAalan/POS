@echo off
chcp 65001 >nul
title POS Plaza San Antonio - Servidor
cd /d "%~dp0Api"

where node >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Node.js no esta instalado. Instalalo con: winget install OpenJS.NodeJS.LTS
  pause
  exit /b 1
)

if not exist node_modules (
  echo Instalando dependencias por primera vez...
  call npm install
)

echo.
echo ==============================================
echo   POS Plaza San Antonio - Servidor
echo ==============================================
echo   En el celular escribe una de estas direcciones
echo   en "Configurar servidor" (puerto 3000):
echo.
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4"') do echo      %%a:3000
echo.
echo   NO cierres esta ventana mientras uses el POS.
echo ==============================================
echo.

node index.js
pause
