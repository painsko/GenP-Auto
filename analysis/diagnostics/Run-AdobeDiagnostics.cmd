@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Collect-AdobeDiagnostics.ps1" %*
if errorlevel 1 pause
