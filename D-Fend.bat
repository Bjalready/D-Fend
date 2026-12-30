@echo off
taskkill /F /IM DOSBox.exe >nul 2>&1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0D-Fend.ps1"
if errorlevel 1 pause
taskkill /F /IM DOSBox.exe >nul 2>&1
