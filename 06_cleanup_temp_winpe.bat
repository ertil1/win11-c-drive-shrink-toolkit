@echo off
chcp 65001 >nul
title 06 - Cleanup Temporary WinPE Files and BCD Entries
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\06_cleanup_temp_winpe.ps1"
echo.
pause
