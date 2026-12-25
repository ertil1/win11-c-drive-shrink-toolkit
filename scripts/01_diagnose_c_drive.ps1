$ErrorActionPreference = "Continue"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Please run as Administrator." -ForegroundColor Red
    exit 1
}

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  Windows 11 C: Drive Shrink Diagnostics" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Secure Boot & HVCI (Memory Integrity)
try {
    $sb = Confirm-SecureBootUEFI
    Write-Host "[Boot]      Secure Boot (UEFI)      : $sb" -ForegroundColor Green
} catch {
    Write-Host "[Boot]      Secure Boot (UEFI)      : Unknown / Legacy BIOS" -ForegroundColor Yellow
}

$hvci = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -ErrorAction SilentlyContinue).Enabled
Write-Host "[Security]  HVCI / Memory Integrity : $(if ($hvci -eq 1) {'ON (may block 3rd-party PreOS BootExecute)'} else {'OFF'})" -ForegroundColor $(if ($hvci -eq 1) {'Yellow'} else {'Green'})

# 2. BitLocker Status
try {
    $bl = Get-BitLockerVolume -MountPoint "C:" -ErrorAction Stop
    $blColor = if ($bl.ProtectionStatus -eq "On" -or $bl.EncryptionPercentage -gt 0) { "Red" } else { "Green" }
    Write-Host "[BitLocker] C: ProtectionStatus     : $($bl.ProtectionStatus) (Encrypted: $($bl.EncryptionPercentage)%)" -ForegroundColor $blColor
} catch {
    Write-Host "[BitLocker] C: Status               : Disabled / Unavailable" -ForegroundColor DarkGray
}

# 3. Hibernation / Fast Startup & Pagefile
$hiber = Get-Item -LiteralPath "C:\hiberfil.sys" -Force -ErrorAction SilentlyContinue
$pf    = Get-Item -LiteralPath "C:\pagefile.sys" -Force -ErrorAction SilentlyContinue
Write-Host "[System]    C:\hiberfil.sys         : $(if ($hiber) {"PRESENT ($([math]::Round($hiber.Length/1GB,2)) GB) - run powercfg /h off"} else {'Absent (OK)'})" -ForegroundColor $(if ($hiber) {'Yellow'} else {'Green'})
Write-Host "[System]    C:\pagefile.sys         : $(if ($pf) {"PRESENT ($([math]::Round($pf.Length/1GB,2)) GB)"} else {'Absent'})" -ForegroundColor White

# 4. NTFS Dirty Flag
$dirty = (& fsutil dirty query C: 2>&1) -join " "
Write-Host "[NTFS]      Dirty Flag              : $dirty" -ForegroundColor $(if ($dirty -match "NOT Dirty") {'Green'} else {'Red'})

# 5. Partition Table & Native Shrink Limit
Write-Host ""
Write-Host "=== Disk 0 Partitions ===" -ForegroundColor Cyan
Get-Partition -DiskNumber 0 | Select-Object PartitionNumber, DriveLetter, Type,
    @{N='Offset_GB';E={[math]::Round($_.Offset/1GB,2)}},
    @{N='Size_GB';E={[math]::Round($_.Size/1GB,2)}} | Format-Table -AutoSize

$volC = Get-Volume -DriveLetter C
Write-Host "[Volume C:] Size: $([math]::Round($volC.Size/1GB,2)) GB | Free: $([math]::Round($volC.SizeRemaining/1GB,2)) GB | Health: $($volC.HealthStatus)" -ForegroundColor White

try {
    $partC = Get-Partition -DriveLetter C
    $suppC = Get-PartitionSupportedSize -DriveLetter C -ErrorAction Stop
    $maxShrinkGB = [math]::Round(($partC.Size - $suppC.SizeMin) / 1GB, 2)
    Write-Host "[Native]    Max Shrinkable (Windows): $maxShrinkGB GB" -ForegroundColor $(if ($maxShrinkGB -ge 45) {'Green'} else {'Yellow'})
} catch {
    Write-Host "[Native]    Max Shrinkable (Windows): BLOCKED ($($_.Exception.Message))" -ForegroundColor Red
}

# 6. Last Unmovable File Blocker (Event ID 259)
Write-Host ""
Write-Host "=== Latest Shrink Blocker (Defrag Event ID 259) ===" -ForegroundColor Cyan
$ev = Get-WinEvent -FilterHashtable @{LogName='Application'; Id=259} -MaxEvents 5 -ErrorAction SilentlyContinue |
    Sort-Object RecordId -Descending | Select-Object -First 1
if ($ev) {
    Write-Host "Time: $($ev.TimeCreated)" -ForegroundColor DarkGray
    Write-Host $ev.Message -ForegroundColor Yellow
} else {
    Write-Host "No Event ID 259 records found yet." -ForegroundColor DarkGray
}
