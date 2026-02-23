@echo off
powershell.exe -ExecutionPolicy Bypass -NoProfile -File "%~dp0setup.ps1" %*
pause
