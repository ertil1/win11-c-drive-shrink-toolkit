$ErrorActionPreference = "Stop"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Please run as Administrator." -ForegroundColor Red
    exit 1
}

# Safety check: BitLocker must be OFF before booting WinPE
try {
    $bl = Get-BitLockerVolume -MountPoint "C:" -ErrorAction Stop
    if ($bl.ProtectionStatus -eq "On" -or $bl.EncryptionPercentage -gt 0) {
        Write-Host "[STOPPED] BitLocker is still active on C: ($($bl.EncryptionPercentage)%)." -ForegroundColor Red
        Write-Host "          Run 02_disable_bitlocker.bat and wait until 0% before proceeding." -ForegroundColor Yellow
        exit 1
    }
} catch {}

# Locate official Microsoft winpe.wim and boot.sdi
$adkBase = "C:\Program Files (x86)\Windows Kits\10\Assessment and Deployment Kit\Windows Preinstallation Environment\amd64"
$srcWim  = Join-Path $adkBase "en-us\winpe.wim"
$sdiCandidates = @(
    (Join-Path $adkBase "Media\Boot\boot.sdi"),
    "C:\DiskGenius_WinPE\boot.sdi",
    "C:\Windows\Boot\DVD\EFI\boot.sdi",
    "C:\Windows\Boot\DVD\PCAT\boot.sdi"
)
$srcSdi = $sdiCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not (Test-Path $srcWim)) {
    Write-Host "[ERROR] Microsoft winpe.wim not found at: $srcWim" -ForegroundColor Red
    Write-Host "        Run 04_install_winpe_and_diskgenius.bat first." -ForegroundColor Yellow
    exit 1
}
if (-not $srcSdi) {
    Write-Host "[ERROR] boot.sdi not found. Run 04_install_winpe_and_diskgenius.bat first." -ForegroundColor Red
    exit 1
}

$dstDir = "C:\WinPE_CHKDSK"
if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Path $dstDir | Out-Null }

# Clean up any previous temporary BCD entries from earlier runs of this script
$guidFile = Join-Path $dstDir "bcd_guids.txt"
if (Test-Path $guidFile) {
    Get-Content $guidFile | Where-Object { $_ -match "^\{[0-9a-fA-F\-]{36}\}$" } | ForEach-Object {
        & bcdedit /delete $_ /cleanup 2>&1 | Out-Null
    }
}

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  Creating One-Shot UEFI Microsoft WinPE Command Prompt Entry" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ">>> Copying winpe.wim and boot.sdi to $dstDir..." -ForegroundColor Green
Copy-Item -LiteralPath $srcWim -Destination "$dstDir\winpe.wim" -Force
Copy-Item -LiteralPath $srcSdi -Destination "$dstDir\boot.sdi" -Force

# Detect UEFI vs Legacy BIOS
$winloadPath = "\Windows\System32\Boot\winload.efi"
if ($env:firmware_type -eq "Legacy") {
    $winloadPath = "\Windows\System32\Boot\winload.exe"
}

Write-Host ">>> Registering temporary one-shot BCD entry ($winloadPath)..." -ForegroundColor Green
$sdiRaw = (& bcdedit /create /d "WinPE CHKDSK SDI" /device) -join " "
if ($sdiRaw -notmatch "(\{[0-9a-fA-F\-]{36}\})") {
    Write-Host "[ERROR] Failed to create RAMDisk device entry: $sdiRaw" -ForegroundColor Red
    exit 1
}
$sdiGuid = $Matches[1]
& bcdedit /set $sdiGuid ramdisksdidevice partition=C: | Out-Null
& bcdedit /set $sdiGuid ramdisksdipath \WinPE_CHKDSK\boot.sdi | Out-Null

$osRaw = (& bcdedit /create /d "WinPE Offline CHKDSK (One-Shot)" /application osloader) -join " "
if ($osRaw -notmatch "(\{[0-9a-fA-F\-]{36}\})") {
    Write-Host "[ERROR] Failed to create WinPE OSLoader entry: $osRaw" -ForegroundColor Red
    exit 1
}
$osGuid = $Matches[1]

& bcdedit /set $osGuid device "ramdisk=[C:]\WinPE_CHKDSK\winpe.wim,$sdiGuid" | Out-Null
& bcdedit /set $osGuid osdevice "ramdisk=[C:]\WinPE_CHKDSK\winpe.wim,$sdiGuid" | Out-Null
& bcdedit /set $osGuid path $winloadPath | Out-Null
& bcdedit /set $osGuid systemroot \Windows | Out-Null
& bcdedit /set $osGuid detecthal yes | Out-Null
& bcdedit /set $osGuid winpe yes | Out-Null
& bcdedit /bootsequence $osGuid | Out-Null

"$osGuid`n$sdiGuid" | Set-Content -Path $guidFile -Encoding ASCII

Write-Host ""
Write-Host "=== Created One-Shot WinPE BCD Entry ===" -ForegroundColor Cyan
& bcdedit /enum $osGuid
Write-Host ""
Write-Host "=================================================================" -ForegroundColor Yellow
Write-Host "  READY! Next reboot will boot ONCE into WinPE Command Prompt." -ForegroundColor Yellow
Write-Host "  (If dual-booting with GRUB, pick 'Windows Boot Manager'.)" -ForegroundColor Cyan
Write-Host "" -ForegroundColor White
Write-Host "  In the black X:\Windows\System32> prompt, run:" -ForegroundColor Green
Write-Host "    1) dir C:\Windows          (verify drive letter; use D: if shifted)" -ForegroundColor White
Write-Host "    2) chkdsk C: /f /x         (repairs `$Bitmap & `$MFT bitmap offline)" -ForegroundColor White
Write-Host "    3) wpeutil reboot          (automatically returns to normal Windows)" -ForegroundColor White
Write-Host "=================================================================" -ForegroundColor Yellow
Write-Host ""

$go = Read-Host "Reboot into WinPE Command Prompt now? [Y/N]"
if ($go -in @("Y","y","E","e")) {
    & shutdown /r /t 0
}
