@echo off
chcp 65001 >nul
title 05 - One-Shot WinPE Command Prompt (Offline chkdsk C: /f /x)
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\05_boot_oneshot_winpe_chkdsk.ps1"
echo.
pause
