@echo off
chcp 65001 >nul
echo Requesting administrator privileges...
powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File C:\Users\Administrator\WorkBuddy\2026-12-18-21-49-36\startup-backup\apply_changes.ps1'"
echo.
echo If a UAC prompt appeared, click Yes. Results will be written to apply_result.txt.
pause
