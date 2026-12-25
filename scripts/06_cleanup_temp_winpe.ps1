$ErrorActionPreference = "Continue"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Please run as Administrator." -ForegroundColor Red
    exit 1
}

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  Cleanup Temporary WinPE Files, BCD Entries & Optional Tools" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Remove temporary BCD entries created by Step 05
$guidFile = "C:\WinPE_CHKDSK\bcd_guids.txt"
if (Test-Path $guidFile) {
    Write-Host ">>> Removing temporary WinPE BCD entries..." -ForegroundColor Green
    Get-Content $guidFile | Where-Object { $_ -match "^\{[0-9a-fA-F\-]{36}\}$" } | ForEach-Object {
        & bcdedit /delete $_ /cleanup
    }
}

# 2. Delete C:\WinPE_CHKDSK and C:\DiskGenius_WinPE
foreach ($dir in @("C:\WinPE_CHKDSK", "C:\DiskGenius_WinPE")) {
    if (Test-Path $dir) {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "[REMOVED] $dir" -ForegroundColor Green
    }
}

# 3. Optionally uninstall ADK + WinPE Add-on (reclaims ~2.5-3 GB)
Write-Host ""
$rmAdk = Read-Host "Uninstall Windows ADK & WinPE Add-on to reclaim ~2.5-3 GB? [Y/N]"
if ($rmAdk -in @("Y","y","E","e")) {
    Write-Host ">>> Uninstalling Windows ADK WinPE Add-on..." -ForegroundColor Green
    & winget uninstall --id Microsoft.WindowsADK.WinPEAddon -e --silent
    Write-Host ">>> Uninstalling Windows ADK..." -ForegroundColor Green
    & winget uninstall --id Microsoft.WindowsADK -e --silent
}

# 4. Optionally uninstall DiskGenius Free
$rmDg = Read-Host "Uninstall DiskGenius Free? [Y/N]"
if ($rmDg -in @("Y","y","E","e")) {
    & winget uninstall --id Eassos.DiskGenius -e --silent
}

Write-Host ""
$volC = Get-Volume -DriveLetter C
Write-Host "[DONE] Current C: Free Space: $([math]::Round($volC.SizeRemaining/1GB,2)) GB / $([math]::Round($volC.Size/1GB,2)) GB" -ForegroundColor Green
