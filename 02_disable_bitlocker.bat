@echo off
chcp 65001 >nul
title 02 - Disable BitLocker on C:
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\02_disable_bitlocker.ps1"
echo.
pause
