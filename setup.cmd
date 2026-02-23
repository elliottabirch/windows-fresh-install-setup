@echo off
powershell.exe -ExecutionPolicy Bypass -NoProfile -File "%~dp0windows\setup.ps1" %*
pause
