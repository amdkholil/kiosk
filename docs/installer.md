# Installer Windows

Installer dibuat otomatis oleh workflow Windows dan menghasilkan satu
`AREA31-Kiosk-Setup-<versi>.exe`.

## Artifact

Setiap run CI menghasilkan dua artifact:

| Artifact | Isi |
|---|---|
| `kiosk-windows-setup` | `AREA31-Kiosk-Setup-<versi>.exe` |
| `kiosk-windows-portable` | `kiosk-windows-portable.zip` |

## Instalasi

1. Unduh artifact `kiosk-windows-setup`.
2. Jalankan `AREA31-Kiosk-Setup-<versi>.exe` sebagai administrator.
3. Isi halaman **Konfigurasi Kiosk**:
   - CRM Base URL, mis. `http://rumahdev.area31.id:8002/`;
   - username dan password perangkat (kosongkan keduanya jika CRM tanpa auth);
   - scanner port, mis. `COM7` (kosongkan jika memakai scanner HID);
   - camera index, biasanya `0`.
4. Pilih opsi **Fullscreen** dan **Izinkan input kode manual**.
5. Centang **Tampilkan input kode manual (debug)** hanya jika scanner belum
   tersedia dan kode akan diketik lewat keyboard fisik. Opsi ini default mati.
6. Selesaikan wizard.

Installer memasang aplikasi ke:

```text
C:\Program Files\AREA31 Kiosk\
```

Shortcut Start Menu dibuat otomatis. Opsi **Jalankan kiosk otomatis saat login**
tercentang secara default dan dapat dilepas saat instalasi.

Saat **Tampilkan input kode manual (debug)** aktif, field input muncul di bagian
bawah layar idle. Nonaktifkan opsi ini untuk produksi agar tampilan kembali
sesuai Qt.

## Lokasi config

Config perangkat disimpan di:

```text
C:\Program Files\AREA31 Kiosk\config\kiosk_config.json
```

Aplikasi membaca file ini dari folder exe, jadi shortcut dengan working
directory berbeda tetap menemukannya.

Field lain yang tidak ditanyakan wizard memakai default aplikasi. Lihat
`config/README-config.md` atau `docs/config.md` untuk daftar lengkap.

## Update dari aplikasi (Windows)

Mulai versi yang memuat fitur updater, kiosk dapat memeriksa update sendiri
dari halaman Config → section **Update Aplikasi**:

1. Buka halaman config (ketuk jam 10 kali).
2. Tekan **Cek Update**. Jika ada versi baru, tampil versi, catatan rilis,
   dan ukuran file.
3. Tekan **Download & Install**. Aplikasi mengunduh setup exe ke folder temp,
   memverifikasi SHA256 terhadap file `.sha256` yang dipublish CI, lalu
   menjalankan installer dan menutup dirinya sendiri.
4. Setujui UAC dan selesaikan wizard instalasi seperti biasa.

Catatan:

- Rilis GitHub WAJIB menyertakan `AREA31-Kiosk-Setup-<versi>.exe.sha256`
  di samping exe (dibuat otomatis oleh CI). Tanpa file ini aplikasi menolak
  menginstal.
- Update hanya tersedia di Windows. Di Linux tombol nonaktif.
- Jangan matikan kiosk saat installer berjalan.

## Upgrade manual

Jalankan installer versi baru. Installer akan:

1. membaca `config/kiosk_config.json` lama;
2. mengisi wizard dengan nilai lama;
3. menimpa config dengan nilai yang diselesaikan di wizard.

Periksa kembali URL dan kredensial sebelum menekan Install. Jika config lama
rusak, installer menampilkan peringatan dan meminta konfirmasi sebelum menimpa.

## Uninstall

Gunakan **Apps & features** / **Add or remove programs**, atau jalankan
`unins000.exe` di folder instalasi. Uninstaller menghapus aplikasi, shortcut,
entri startup, dan `config/kiosk_config.json`.

## Runtime Visual C++

Build sudah menyertakan runtime Visual C++ di folder aplikasi:

```text
msvcp140.dll
msvcp140_1.dll
msvcp140_2.dll
vcruntime140.dll
vcruntime140_1.dll
concrt140.dll
```

Jadi installer dan portable tidak membutuhkan instalasi **Visual C++
Redistributable** terpisah. DLL tersebut berasal dari paket redistribusi
Microsoft Visual C++ di mesin build dan disalin app-local. Jika muncul error
`MSVCP140.dll was not found`, pastikan file DLL tersebut ada di folder yang sama
dengan `rebuild_flutter.exe`.

## Portable

`kiosk-windows-portable.zip` berisi folder aplikasi tanpa installer. Cocok untuk
testing atau rollback.

1. Ekstrak zip ke folder yang diinginkan.
2. Salin `config/kiosk_config.example.json` menjadi `config/kiosk_config.json`.
3. Edit nilainya, lalu jalankan `rebuild_flutter.exe`.

Portable tidak membuat shortcut atau autostart. Zip hanya membawa config contoh,
bukan kredensial asli.

## Keamanan dan keterbatasan

- `config/kiosk_config.json` disimpan **plaintext** karena aplikasi membacanya
  langsung dari disk. Batasi akses user kiosk dan jangan membagikan file ini.
- Edit dari halaman config disimpan ke `%LOCALAPPDATA%\AREA31 Kiosk\kiosk_config.json`
  agar tidak memerlukan hak administrator dan tidak tertimpa upgrade.
- Folder `Program Files` hanya bisa diedit dengan hak administrator.
- Installer belum ditandatangani (code signing). Windows SmartScreen dapat
  menampilkan peringatan; pilih **More info → Run anyway** hanya untuk file yang
  berasal dari artifact CI resmi.
- Antivirus dapat memindai artefak lebih lambat karena ukuran installer besar.

## Build lokal (Windows)

```powershell
flutter build windows --release
$release = "build\windows\x64\runner\Release"
New-Item -ItemType Directory -Force "$release\config" | Out-Null
Copy-Item "config\kiosk_config.example.json" "$release\config\kiosk_config.example.json" -Force
Copy-Item "docs\config.md" "$release\config\README-config.md" -Force
& "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" installer\kiosk.iss `
  "/DSourceDir=$PWD\$release" `
  "/DOutputDir=$PWD\dist" `
  /DAppVersion=1.0.0 `
  /DAppVersionWin=1.0.0.1 `
  /DAppBuild=1
```

Hasilnya ada di `dist\AREA31-Kiosk-Setup-1.0.0.exe`.

## Terjemahan wizard

`installer/Indonesian.isl` berasal dari terjemahan tidak resmi Inno Setup
(Indonesian, oleh MozaikTM, diperbarui Edward Tie). Lisensi mengikuti Inno Setup.
