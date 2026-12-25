# Windows 11 C: Diski Küçültme Araç Seti (`$Mft::$DATA` ve `$Bitmap` Kesin Çözüm — USB Gerekmez)

🇬🇧 **[English Documentation (README.md)](README.md)**

Windows 11 (24H2 / 25H2 / Insider) üzerinde `C:` diskinde onlarca GB boş alan olmasına rağmen **bölüm küçültme (shrink)** yapılamadığında — özellikle **Ubuntu / Linux Dual-Boot** için alan açarken veya mevcut Linux bölümünü büyütürken — karşılaşılan kilitlenmeleri USB veya WinRE olmadan çözen PowerShell + WinPE araç setidir.

> [!IMPORTANT]
> ### ⭐ Kesin Çözüm (Kilitlenmeyi %100 Çözen Asıl Adım)
> Windows 11'de açılıştaki `chkdsk /offlinescanandfix` ve `chkdsk /f` çoğu zaman temiz görünen diski atlar, WinRE'de Komut İstemi olmayabilir ve DiskGenius WinPE komut istemini (`Shift+F10` / `Ctrl+Shift+Esc`) kilitler — bu yüzden gizli `$Bitmap` / `$MFT` bitmap hataları temizlenemez ve **GParted, MiniTool (Code 40), AOMEI (Code 48) ve DiskGenius WinPE**'nin dördü de işlemi iptal eder.
>
> **Bunu %100 bypass eden kesin yol (USB ve WinRE gerekmez):**
> 1. BitLocker'ın kapalı olduğundan emin olun (`02_disable_bitlocker.bat`), ardından **`04_install_winpe_and_diskgenius.bat`** ile minimal resmi Microsoft ADK (`winpe.wim`) + DiskGenius Free kurun.
> 2. **`05_boot_oneshot_winpe_chkdsk.bat`** çalıştırın → `bcdedit /bootsequence` ile **tek seferlik saf Microsoft WinPE Komut İstemi** oluşturur ve yeniden başlatmada doğrudan kilitsiz `X:\Windows\System32>` ekranını açar *(GRUB çıkarsa **Windows Boot Manager** seçin)*.
> 3. Siyah WinPE ekranında `dir C:\Windows` ile sürücü harfini doğrulayıp *(boşsa `D:` kullanın)* şu 2 komutu yazın:
>    ```cmd
>    chkdsk C: /f /x
>    wpeutil reboot
>    ```
>    `$Bitmap` ve `$MFT` bitmap hataları 20–30 saniyede çevrimdışı onarılır ve bilgisayar otomatik normal Windows'a döner.
> 4. **DiskGenius** → `Local Disk (C:)` → **Resize Partition** (`Space of Front Part: 0.00KB`, `Space of Rear Part: 50.00GB`) → **Start** deyin — DiskGenius WinPE artık **0 hata** ile 50 GB'ı anında ayırır!

---

## Hangi Sorunları Çözer?

| Karşılaşılan Hata / Sorun | Gerçek Sebep | Bu Araç Seti Nasıl Çözer? |
|---|---|---|
| Disk Yönetimi bol boş alana rağmen **`0 MB`** / **`0.24 GB`** küçültülebilir gösteriyor | **Olay Kimliği (Event ID) 259:** diskin en sonuna yapışan taşınamaz `\pagefile.sys::$DATA` veya **`\$Mft::$DATA`** parçası | Event ID 259'u teşhis eder; `hiberfil.sys` / VSS / USN Journal temizler ve çevrimdışı **Microsoft WinPE + DiskGenius** ile `$Mft`'yi güvenle taşır |
| **GParted (`ntfsresize`)** ~10 saniyede hata verip iptal ediyor | Çevrimdışı onarım gerektiren gizli NTFS `$Bitmap` / `$MFT` bitmap uyuşmazlığı | Tek seferlik saf Microsoft WinPE Komut İstemi'nde gerçek çevrimdışı **`chkdsk C: /f /x`** çalıştırır |
| **MiniTool Partition Wizard** PreOS **`Error Code: 40` / `Failed to Write sectors`** veriyor | Windows 11 **Bellek Bütünlüğü (HVCI)**, `BootExecute` modunda `C:`'ye ham sektör yazımını engelliyor + `$Bitmap` hatası | `BootExecute` yerine resmi Microsoft **Windows PE (`winpe.wim`)** ortamını kullanır |
| **AOMEI Partition Assistant** PreOS **`Information Code: 48`** veriyor | Aynı `$Bitmap` / `$MFT` bitmap hatası + Windows 11 PreOS kısıtı | Önce saf WinPE'de `$Bitmap` hatalarını sıfırlar |
| **DiskGenius WinPE** şu hatayı veriyor:<br>`Some free clusters are marked as used in $Bitmap`<br>`Some free file records are marked as used in the bitmap of $MFT` | Canlı `chkdsk /scan` bu `$Bitmap` hatalarını onaramaz; açılıştaki `chkdsk /f` ise temiz görünen diski atlayabilir | **`05_boot_oneshot_winpe_chkdsk.bat`**, USB veya WinRE gerektirmeden **tek seferlik Microsoft WinPE Komut İstemi** açar; `chkdsk C: /f /x` 20 saniyede hatayı siler |
| Windows Kurtarma (WinRE) menüsünde **Komut İstemi** seçeneği yok | Devre dışı veya kısıtlı WinRE | Resmi imzalı Microsoft ADK `winpe.wim` ile (**Secure Boot AÇIK** kalacak şekilde) WinRE'ye ihtiyaç duymadan çalışır |

---

## Script Listesi

Tüm `.bat` dosyaları otomatik olarak Yönetici (UAC) izni ister ve `scripts/` klasöründeki ilgili PowerShell dosyasını çalıştırır:

1. **`01_diagnose_c_drive.bat`** — Sadece okuma (teşhis): Secure Boot, HVCI (Bellek Bütünlüğü), BitLocker, `hiberfil.sys`, `pagefile.sys`, NTFS Dirty bayrağı, disk bölümleri, Windows küçültme limiti ve engelleyen dosyayı (**Event ID 259**) gösterir.
2. **`02_disable_bitlocker.bat`** — `C:` BitLocker durumunu kontrol eder ve şifre çözmeyi başlatır (`manage-bde -off C:`). Disk küçültmeden önce `%0` olması **şarttır**.
3. **`03_prep_shrink_cleanup.bat`** — Hızlı Başlatma/Hazırda Bekletme'yi kapatır (`powercfg /h off`), eski VSS gölge kopyalarını siler, bozuk USN günlüğünü sıfırlar (`fsutil usn deletejournal /d C:`), `chkdsk C: /scan` ve isteğe bağlı `defrag C: /X` çalıştırır; Windows izin verirse doğrudan küçültür.
4. **`04_install_winpe_and_diskgenius.bat`** — `winget` ile **minimal** Microsoft Windows ADK (yalnızca `DeploymentTools`), **WinPE Add-on** (`winpe.wim`) ve **DiskGenius Free** kurar.
5. **`05_boot_oneshot_winpe_chkdsk.bat`** — Resmi `winpe.wim` için **tek seferlik** (`bcdedit /bootsequence`) UEFI/BIOS WinPE Komut İstemi açılış kaydı oluşturur. Bir sonraki yeniden başlatmada doğrudan `X:\Windows\System32>` açılır, ardından normal Windows'a otomatik döner.
6. **`06_cleanup_temp_winpe.bat`** — İşlem bittikten sonra `C:\WinPE_CHKDSK`, geçici BCD kayıtları ve `C:\DiskGenius_WinPE` klasörünü siler; isterseniz Windows ADK / WinPE ve DiskGenius'u da kaldırıp ~3 GB geri açar.

---

## Adım Adım Kullanım

> **Disk bölümü değiştirmeden önce önemli dosyalarınızı mutlaka yedekleyin.** Dizüstü bilgisayar şarjda olmalıdır.

1. **`01_diagnose_c_drive.bat`** çalıştırın.
   - BitLocker açıksa önce **`02_disable_bitlocker.bat`** çalıştırıp `%0` olmasını bekleyin.
2. **`03_prep_shrink_cleanup.bat`** çalıştırın.
   - Windows yerel olarak küçültmeye izin verirse işlem burada biter!
3. Hâlâ **`\$Mft::$DATA`** yüzünden takılıyorsa **`04_install_winpe_and_diskgenius.bat`** çalıştırın.
4. **`05_boot_oneshot_winpe_chkdsk.bat`** çalıştırıp yeniden başlatın *(GRUB varsa **Windows Boot Manager** seçin)*.
   - Açılan siyah `X:\Windows\System32>` ekranında sırayla yazın:
     ```cmd
     dir C:\Windows
     chkdsk C: /f /x
     wpeutil reboot
     ```
     *(Eğer `dir C:\Windows` boşsa Windows geçici `D:` harfindedir — `chkdsk D: /f /x` yazın.)*
   - `$Bitmap` ve `$MFT` onarımı 20–40 saniyede bitince `wpeutil reboot` ile normal Windows'a dönün.
5. **DiskGenius**'u açın → **`Local Disk (C:)`** → Sağ tık → **Resize Partition**:
   - **`Space of Front Part`: `0.00KB`** kalsın (`Starting Sector` değişmesin!).
   - **`Space of Rear Part`:** Ayırmak istediğiniz boyut (ör. **`50.00GB`**, `Keep Unallocated`).
   - **`Start`** → DiskGenius WinPE'ye yeniden başlatıp **50 GB**'ı temizce ayırır!
6. *(Opsiyonel — Aradaki Kurtarma bölümlerini kaydırıp mevcut Ubuntu `Ext4` bölümünü büyütmek için)*:
   - Her küçük **MS Recovery** (~700–900 MB) bölümüne sağ tık → **Resize Partition**:
     - **`Space of Front Part: 0.00KB`**, **`Space of Rear Part: 50.00GB`** yapın ve **`New Capacity`'nin kendi orijinal ~700–900 MB boyutunda kaldığından** emin olun (**50 GB'a büyütmeyin!**) → **Start**.
   - 50 GB boş alan doğrudan Ubuntu **`Ext4`** bölümünün soluna gelince:
     - **`Ext4`** → Sağ tık → **Resize Partition** → **`Space of Front Part: 0.00KB`**, **`Space of Rear Part: 0.00KB`** → **`New Capacity`**'nin +50 GB arttığını doğrulayıp **`Start`** deyin!
7. Her şey bittikten sonra **`06_cleanup_temp_winpe.bat`** çalıştırıp geçici WinPE/BCD/ADK dosyalarını temizleyin.

---

## Dual-Boot Saat Kayması Çözümü
Ubuntu'dan Windows'a dönünce saat 3 saat kayıyorsa Ubuntu terminalinde 1 kez çalıştırın:
```bash
sudo timedatectl set-local-rtc 1 --adjust-system-clock
```

## Lisans
[MIT Lisansı](LICENSE)
