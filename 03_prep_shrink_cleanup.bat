@echo off
chcp 65001 >nul
title 03 - Prep C: Drive (Hibernation, VSS, USN Journal, Scan)
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\03_prep_shrink_cleanup.ps1"
echo.
pause
