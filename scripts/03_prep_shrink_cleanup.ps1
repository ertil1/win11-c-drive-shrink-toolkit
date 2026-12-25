$ErrorActionPreference = "Continue"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Please run as Administrator." -ForegroundColor Red
    exit 1
}

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  Prepare C: Drive for Shrinking (Hibernation, VSS, USN, Scan)" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Disable Hibernation & Fast Startup
Write-Host ">>> 1/4 Disabling Hibernation & Fast Startup (powercfg /h off)..." -ForegroundColor Green
& powercfg /h off 2>&1 | Out-Null
Write-Host "    Done (removes C:\hiberfil.sys and prevents NTFS Fast Startup locks)." -ForegroundColor White

# 2. Clean old Volume Shadow Copies (VSS)
Write-Host ">>> 2/4 Clearing old Volume Shadow Copies (VSS) on C:..." -ForegroundColor Green
& vssadmin delete shadows /for=C: /all /quiet 2>&1 | Out-Null
Write-Host "    Done." -ForegroundColor White

# 3. Reset USN Change Journal (clears corrupt page-boundary entries safely)
Write-Host ">>> 3/4 Resetting NTFS USN Journal (safe; Windows recreates it cleanly)..." -ForegroundColor Green
& fsutil usn deletejournal /d C:
Write-Host ""

# 4. Run online NTFS scan
Write-Host ">>> 4/4 Running online NTFS scan (chkdsk C: /scan)..." -ForegroundColor Green
& chkdsk C: /scan
Write-Host ""

# Optional: Free-space consolidation + native shrink check
$doDefrag = Read-Host "Run Windows native free-space consolidation (defrag C: /X)? Takes 2-10 min [Y/N]"
if ($doDefrag -in @("Y","y","E","e")) {
    Write-Host ">>> Running defrag C: /X /U /V..." -ForegroundColor Green
    & defrag C: /X /U /V
}

Write-Host ""
Write-Host "=== Checking Windows Native Shrink Limit ===" -ForegroundColor Cyan
try {
    $partC = Get-Partition -DriveLetter C
    $suppC = Get-PartitionSupportedSize -DriveLetter C -ErrorAction Stop
    $maxGB = [math]::Round(($partC.Size - $suppC.SizeMin) / 1GB, 2)
    Write-Host "[INFO] Max native shrinkable space on C: : $maxGB GB" -ForegroundColor Green

    if ($maxGB -ge 20) {
        $want = Read-Host "Enter GB to shrink natively right now (or press Enter to skip)"
        if (-not [string]::IsNullOrWhiteSpace($want)) {
            $shrinkGB = [double]$want
            if ($shrinkGB -gt 0 -and $shrinkGB -le $maxGB) {
                $newBytes = [uint64]($partC.Size - ([uint64]$shrinkGB * 1GB))
                $newBytes = [uint64]([math]::Floor($newBytes / 1MB) * 1MB)
                if ($newBytes -lt $suppC.SizeMin) { $newBytes = $suppC.SizeMin }
                Resize-Partition -DriveLetter C -Size $newBytes
                Write-Host "[SUCCESS] C: shrunk by $shrinkGB GB natively!" -ForegroundColor Green
            }
        }
    } else {
        Write-Host "[INFO] Native Windows shrink is still blocked (likely by `$Mft::`$DATA near end of volume)." -ForegroundColor Yellow
        Write-Host "       Proceed to Step 04 (Install WinPE + DiskGenius) and Step 05 (One-Shot WinPE chkdsk)." -ForegroundColor Cyan
    }
} catch {
    Write-Host "[WARN] Native shrink query failed: $($_.Exception.Message)" -ForegroundColor Yellow
    Write-Host "       Proceed to Step 04 + Step 05 to repair NTFS offline in WinPE." -ForegroundColor Cyan
}
