$ErrorActionPreference = "Continue"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Please run as Administrator." -ForegroundColor Red
    exit 1
}

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  Disable BitLocker Encryption on C: (Required Before Resizing)" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ""

& manage-bde -status C:
Write-Host ""

$bl = Get-BitLockerVolume -MountPoint "C:" -ErrorAction SilentlyContinue
if ($bl -and ($bl.ProtectionStatus -eq "On" -or $bl.EncryptionPercentage -gt 0)) {
    $ans = Read-Host "Turn off BitLocker decryption on C: now? (Safe, runs in background) [Y/N]"
    if ($ans -in @("Y","y","E","e")) {
        & manage-bde -off C:
        Write-Host ""
        Write-Host "[OK] Decryption started in the background." -ForegroundColor Green
        Write-Host "     Wait until Percentage Encrypted reaches 0.0% before shrinking C:." -ForegroundColor Yellow
        Write-Host "     You can re-run this script anytime to check progress." -ForegroundColor Cyan
        Write-Host ""
        & manage-bde -status C:
    } else {
        Write-Host "Cancelled." -ForegroundColor Cyan
    }
} else {
    Write-Host "[OK] C: is already fully decrypted (BitLocker Off)." -ForegroundColor Green
}
