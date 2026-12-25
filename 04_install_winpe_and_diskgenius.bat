@echo off
chcp 65001 >nul
title 04 - Install Minimal Windows ADK + WinPE + DiskGenius Free
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\04_install_winpe_and_diskgenius.ps1"
echo.
pause
