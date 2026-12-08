# Proposal

## Why

Config kiosk saat ini hanya bisa diubah lewat file JSON di `Program Files` atau wizard installer, yang memerlukan akses administrator. Operator perlu cara mengubah konfigurasi langsung di perangkat tanpa membuka file secara manual.

## What Changes

- Menambahkan halaman konfigurasi penuh (bukan modal/dialog) yang dibuka dari layar idle lewat 10 kali tap pada jam dengan jeda maksimal 400 ms antar tap.
- Menyimpan konfigurasi ke file user-writable `%LOCALAPPDATA%\AREA31 Kiosk\kiosk_config.json`, dengan file config di folder exe sebagai seed/awal.
- Urutan pembacaan config: `KIOSK_CONFIG` → user config → config executable.
- Halaman config dapat mengubah field operasional utama dan field lanjutan, memvalidasi sebelum menyimpan, membuat backup, menulis file secara atomik, lalu menampilkan tombol **Restart Now**.
- Saat halaman config terbuka, scanner serial/HID dan video carousel di-pause, lalu dilanjutkan saat halaman ditutup.
- Tombol **Restart Now** meluncurkan ulang proses aplikasi.
- BREAKING: konfigurasi yang diedit dari UI tidak lagi ditulis ke `Program Files`; installer tetap menulis seed config di folder aplikasi.

## Capabilities

### New Capabilities

- `kiosk-config-editor`: halaman config, gesture pembuka, validasi, penyimpanan, dan restart aplikasi.

### Modified Capabilities

- `kiosk-configuration`: urutan sumber konfigurasi dan lokasi file hasil edit UI.

## Impact

- **Code**: `_Clock`/`IdleScreen`, `KioskShell`, `KioskServices`, config repository/writer, halaman config baru.
- **UI**: halaman config 768x1366 dengan section Basic dan Advanced.
- **Storage**: file config user di `%LOCALAPPDATA%`, backup file, atomic write.
- **Runtime**: media dan scanner di-pause saat config page aktif; restart process.
- **Security**: gesture 10x jam bukan autentikasi; password tetap plaintext di file config seperti sebelumnya.
- **Risks**: restart process saat kiosk dijalankan dari shortcut/autostart, permission path user, dan perubahan config yang baru aktif setelah restart.
