@echo off
chcp 65001 >nul
title 01 - Diagnose Windows 11 C: Shrink Blockers
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\01_diagnose_c_drive.ps1"
echo.
pause
