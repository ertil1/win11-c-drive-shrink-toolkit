$ErrorActionPreference = "Continue"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Please run as Administrator." -ForegroundColor Red
    exit 1
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] winget was not found. Install 'App Installer' from Microsoft Store first." -ForegroundColor Red
    exit 1
}

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  Install Minimal Windows ADK + WinPE Add-on + DiskGenius Free" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "This installs ONLY DeploymentTools + WinPE (not full ADK bloat) + DiskGenius Free." -ForegroundColor White
Write-Host ""

Write-Host ">>> 1/3 Installing Windows ADK (DeploymentTools only)..." -ForegroundColor Green
& winget install --id Microsoft.WindowsADK -e --accept-source-agreements --accept-package-agreements --override "/features OptionId.DeploymentTools /quiet /norestart /ceip off"

Write-Host ""
Write-Host ">>> 2/3 Installing Windows ADK WinPE Add-on..." -ForegroundColor Green
& winget install --id Microsoft.WindowsADK.WinPEAddon -e --accept-source-agreements --accept-package-agreements --override "/features OptionId.WindowsPreinstallationEnvironment /quiet /norestart /ceip off"

Write-Host ""
Write-Host ">>> 3/3 Installing DiskGenius Free..." -ForegroundColor Green
& winget install --id Eassos.DiskGenius -e --accept-source-agreements --accept-package-agreements

Write-Host ""
$wimPath = "C:\Program Files (x86)\Windows Kits\10\Assessment and Deployment Kit\Windows Preinstallation Environment\amd64\en-us\winpe.wim"
$dgPath  = "C:\Program Files\DiskGenius\DiskGenius.exe"

Write-Host "=== Verification ===" -ForegroundColor Cyan
Write-Host "winpe.wim present : $(Test-Path $wimPath)" -ForegroundColor $(if (Test-Path $wimPath) {'Green'} else {'Red'})
Write-Host "DiskGenius present: $(Test-Path $dgPath)" -ForegroundColor $(if (Test-Path $dgPath) {'Green'} else {'Red'})
Write-Host ""
Write-Host "Next: Run 05_boot_oneshot_winpe_chkdsk.bat to run offline chkdsk C: /f /x in pure WinPE." -ForegroundColor Yellow
