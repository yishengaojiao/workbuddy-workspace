@echo off
chcp 65001 >nul
echo Requesting administrator privileges...
powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File C:\Users\Administrator\WorkBuddy\2026-12-18-21-49-36\startup-backup\round3\fix_remaining.ps1'"
echo.
echo If a UAC prompt appeared, click Yes. Results: fix_result.txt in round3 folder.
pause
