# Windows 11 C: Drive Shrink Toolkit (`$Mft::$DATA` & `$Bitmap` Fix — No USB Required)

🇹🇷 **[Türkçe Rehber için tıklayın (README.tr.md)](README.tr.md)**

A practical, battle-tested PowerShell + WinPE toolkit for solving the notorious **Windows 11 (24H2 / 25H2 / Insider)** `C:` partition shrink deadlock — especially when preparing or expanding space for a **Linux / Ubuntu dual-boot** setup without wiping Windows or fighting WinRE / Live USB loops.

> [!IMPORTANT]
> ### ⭐ The Definitive Fix (What Actually Broke the Deadlock)
> On Windows 11, boot-time `chkdsk /offlinescanandfix` / `chkdsk /f` frequently skips clean-flagged volumes, WinRE often lacks a Command Prompt, and DiskGenius WinPE locks out `cmd.exe` (`Shift+F10` / `Ctrl+Shift+Esc` disabled) — leaving hidden `$Bitmap` / `$MFT` bitmap errors that cause **GParted, MiniTool (Code 40), AOMEI (Code 48), and DiskGenius WinPE** to all abort.
>
> **The 100% working bypass (no USB, no WinRE needed):**
> 1. Run **`04_install_winpe_and_diskgenius.bat`** (installs minimal signed Microsoft ADK `winpe.wim` + DiskGenius Free). *(Make sure BitLocker is `Off` first via Step 02!)*
> 2. Run **`05_boot_oneshot_winpe_chkdsk.bat`** → creates a **one-shot UEFI Microsoft WinPE Command Prompt** (`bcdedit /bootsequence`) and reboots straight into an unlocked `X:\Windows\System32>` prompt *(select **Windows Boot Manager** if GRUB appears)*.
> 3. In WinPE CMD, verify the drive letter (`dir C:\Windows` — use `D:` if shifted) and run:
>    ```cmd
>    chkdsk C: /f /x
>    wpeutil reboot
>    ```
>    This repairs `$Bitmap` and `$MFT` bitmap errors offline in 20–30 seconds and automatically boots back into normal Windows.
> 4. Open **DiskGenius** → right-click **`Local Disk (C:)`** → **Resize Partition** (`Space of Front Part: 0.00KB`, `Space of Rear Part: 50.00GB`) → **Start**. DiskGenius WinPE now passes with **0 errors** and frees the space immediately!

---

## What Problems Does This Solve?

If you have 70+ GB free on `C:` and hit **any** of these errors, this toolkit fixes the exact chain of root causes:

| Symptom / Error | Real Root Cause | How This Toolkit Fixes It |
|---|---|---|
| Windows Disk Management shows **`0 MB`** or **`0.24 GB`** available to shrink despite huge free space | **Event ID 259:** unmovable `\pagefile.sys::$DATA` or secondary **`\$Mft::$DATA`** fragment parked at the very end of `C:` | Diagnoses Event ID 259, clears `hiberfil.sys` / VSS / USN Journal, and uses offline **Microsoft WinPE + DiskGenius** to relocate `$Mft` safely |
| **GParted (`ntfsresize`)** aborts in ~10 seconds | Hidden offline NTFS `$Bitmap` / `$MFT` bitmap inconsistency (and/or `ntfsfix` dirty flag) | Runs genuine offline **`chkdsk C: /f /x`** from a one-shot Microsoft WinPE Command Prompt |
| **MiniTool Partition Wizard** PreOS fails with **`Error Code: 40` / `Failed to Write sectors (ntfsresize.cpp)`** | Windows 11 **Memory Integrity (HVCI)** blocks `BootExecute` raw sector writes to mounted `C:` + `$Bitmap` errors | Uses genuine **Microsoft Windows PE** (`winpe.wim`) instead of `BootExecute` PreOS |
| **AOMEI Partition Assistant** PreOS fails with **`Information Code: 48`** | Same offline `$Bitmap` / `$MFT` bitmap mismatch + Windows 11 PreOS restriction | Repairs `$Bitmap` & `$MFT` bitmap offline first in pure Microsoft WinPE |
| **DiskGenius WinPE** reports:<br>`Some free clusters are marked as used in $Bitmap`<br>`Some free file records are marked as used in the bitmap of $MFT` | Online `chkdsk /scan` cannot fix offline `$Bitmap` / `$MFT` bitmap mismatches, and boot-time `chkdsk /f` skips clean-flagged volumes | **`05_boot_oneshot_winpe_chkdsk.bat`** creates a **one-shot UEFI Microsoft WinPE Command Prompt** (no USB, no WinRE required!) so `chkdsk C: /f /x` fixes it in 20 seconds |
| Windows Recovery (WinRE) has **no Command Prompt** option | Disabled or minimal WinRE image | Bypasses WinRE completely using official signed Microsoft ADK `winpe.wim` (100% **Secure Boot** compatible!) |
| Dual-booting **Ubuntu + FACEIT / Windows 11** with **Secure Boot ON** | Many guides tell you to disable Secure Boot | Works cleanly with **Secure Boot enabled** end-to-end |

---

## Toolkit Contents

All `.bat` launchers automatically request Administrator (UAC) elevation and run their matching PowerShell scripts inside `scripts/`:

| Script | Purpose |
|---|---|
| `01_diagnose_c_drive.bat` | Read-only diagnostic: checks Secure Boot, HVCI (Memory Integrity), BitLocker, `hiberfil.sys`, `pagefile.sys`, NTFS Dirty flag, partition layout, Windows native max shrink size, and Defrag **Event ID 259** (the exact unmovable file blocking shrink). |
| `02_disable_bitlocker.bat` | Checks `C:` BitLocker status and safely starts background decryption (`manage-bde -off C:`). **Required** before shrinking `C:` or booting WinPE. |
| `03_prep_shrink_cleanup.bat` | Disables Hibernation / Fast Startup (`powercfg /h off`), deletes old VSS shadow copies, resets corrupt NTFS USN Change Journals (`fsutil usn deletejournal /d C:`), runs online `chkdsk C: /scan`, optionally runs `defrag C: /X`, and shrinks `C:` natively if Windows allows it. |
| `04_install_winpe_and_diskgenius.bat` | Installs **minimal** Microsoft Windows ADK (`OptionId.DeploymentTools` only — no multi-GB bloat), official **Windows ADK WinPE Add-on** (`winpe.wim`), and **DiskGenius Free** via `winget`. |
| `05_boot_oneshot_winpe_chkdsk.bat` | Creates a clean **one-shot** UEFI/BIOS BCD boot entry (`bcdedit /bootsequence`) to official Microsoft `winpe.wim` (`X:\Windows\System32\cmd.exe`) so you can run genuine offline `chkdsk C: /f /x` without a USB drive or WinRE. Automatically returns to normal Windows on the next reboot. |
| `06_cleanup_temp_winpe.bat` | Deletes `C:\WinPE_CHKDSK`, removes the temporary BCD entries, removes `C:\DiskGenius_WinPE`, and optionally uninstalls Windows ADK / WinPE Add-on / DiskGenius to reclaim ~3 GB on `C:`. |

---

## Step-by-Step Workflow

> **Always back up important data before modifying disk partitions.** Keep laptops plugged into AC power during resize operations.

### Step 1 — Diagnose What Is Blocking `C:`
Run **`01_diagnose_c_drive.bat`**. Check:
- **BitLocker:** Must be `Off` (`0%`). If active, run **`02_disable_bitlocker.bat`** and wait until decryption reaches `0.0%`.
- **Event ID 259:** Tells you if `\pagefile.sys::$DATA` or `\$Mft::$DATA` is blocking Windows native shrink.

### Step 2 — Clean Up Locks & Try Native Shrink First
Run **`03_prep_shrink_cleanup.bat`**.
- Disables Fast Startup (`hiberfil.sys`), clears VSS snapshots, resets any corrupt USN Journal entry, and runs `chkdsk C: /scan`.
- If Windows now allows shrinking natively (no `$Mft` stuck at the end), the script can shrink `C:` right away and you're done!

### Step 3 — If Blocked by `\$Mft::$DATA`: Install Minimal WinPE + DiskGenius
Run **`04_install_winpe_and_diskgenius.bat`**.
- Installs only `DeploymentTools` + `WinPE Add-on` + `DiskGenius Free` via `winget`.

### Step 4 — Fix Offline `$Bitmap` / `$MFT` Errors in Pure Microsoft WinPE (No USB Needed!)
Run **`05_boot_oneshot_winpe_chkdsk.bat`** and reboot (`Y`).
- *(If you already have GRUB installed, select **Windows Boot Manager**.)*
- Your PC boots once directly into **`X:\Windows\System32>`**:
  ```cmd
  dir C:\Windows
  chkdsk C: /f /x
  wpeutil reboot
  ```
  *(If `dir C:\Windows` is empty, your Windows partition was temporarily assigned `D:` in WinPE — run `chkdsk D: /f /x` instead.)*
- Wait ~20–40 seconds until `$Bitmap` and `$MFT` bitmap corrections finish, then run `wpeutil reboot` to return automatically to normal Windows.

### Step 5 — Shrink `C:` in DiskGenius WinPE (and Optionally Move Recovery + Expand Ubuntu `Ext4`)
1. Open **DiskGenius** → right-click **`Local Disk (C:)`** → **Resize Partition**:
   - Keep **`Space of Front Part`** at **`0.00KB`** (do **NOT** change `Starting Sector`!).
   - Set **`Space of Rear Part`** to the amount you want to free (e.g. **`50.00GB`**) with **`Keep Unallocated`**.
   - Click **Start** → confirm reboot into **DiskGenius WinPE**.
   - Because `$Bitmap` / `$MFT` were repaired in Step 4, DiskGenius WinPE cleanly relocates `$Mft` and frees your 50 GB!
2. *(Optional — Expanding an existing Linux/Ubuntu `Ext4` partition behind Windows Recovery partitions)*:
   - Right-click each small **MS Recovery** partition (`~700–900 MB`) → **Resize Partition**:
     - Set **`Space of Front Part: 0.00KB`**, **`Space of Rear Part: 50.00GB`**, and make sure **`New Capacity` stays at its original ~700–900 MB** (do **not** expand Recovery to 50 GB!). Click **Start**.
   - Once the 50 GB unallocated space sits directly to the left of your Ubuntu **`Ext4`** partition:
     - Right-click **`Ext4`** → **Resize Partition** → set **`Space of Front Part: 0.00KB`** and **`Space of Rear Part: 0.00KB`** → verify **`New Capacity`** increased by +50 GB → click **Start** (takes ~4–10 min on NVMe; keep plugged in!).

### Step 6 — Clean Up Temporary WinPE & ADK Files
Run **`06_cleanup_temp_winpe.bat`** to remove temporary `C:\WinPE_CHKDSK`, temporary BCD entries, `C:\DiskGenius_WinPE`, and optionally uninstall Windows ADK / WinPE Add-on to reclaim ~3 GB on `C:`.

---

## Dual-Boot Bonus Tip (Clock Drift Fix)
If Windows shows a 3-hour (or timezone offset) clock shift after booting Ubuntu, run once in Ubuntu terminal:
```bash
sudo timedatectl set-local-rtc 1 --adjust-system-clock
```

## License
[MIT License](LICENSE) — use, modify, and share freely.
