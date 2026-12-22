# Proposal

## Why

Aplikasi kiosk tidak menyimpan log ke file; semua output hanya ke console
sehingga error produksi (mis. `Failed Connect to Server [1001]` di Windows)
tidak bisa dilacak setelah aplikasi ditutup atau dijalankan dari shortcut.
Dibutuhkan log file persisten dengan retensi terbatas agar investigasi tetap
mungkin tanpa memenuhi disk.

## What Changes

- Menambahkan logger file harian `kiosk-YYYY-MM-DD.log` di direktori log
  aplikasi (`%LOCALAPPDATA%\AREA31 Kiosk\logs\` di Windows,
  `~/.local/share/AREA31 Kiosk/logs/` di Linux).
- Retensi otomatis **7 hari**: file log harian yang lebih tua dihapus saat
  startup dan saat berganti hari.
- Menyambungkan log kiosk (`debugPrint`, error tak tertangkap, kegagalan
  transport CRM seperti URL, tipe error, durasi, status code) ke sink file.
- Redaksi data sensitif (`password`, `username`, `authorization`, `token`,
  `photo_data`) dan pemotongan baris panjang/body respons agar file log tidak
  membengkak.
- Logger file bersifat fail-safe: kegagalan menulis log tidak menghentikan
  aplikasi.

## Capabilities

### New Capabilities

- `kiosk-logging`: log file harian persisten, retensi 7 hari, redaksi data
  sensitif, dan sifat fail-safe untuk pencatatan error runtime kiosk.

### Modified Capabilities

- (tidak ada perubahan requirement spec yang sudah ada)

## Impact

- Modul baru `lib/core/logging/kiosk_file_logger.dart`.
- `lib/bootstrap.dart`: pemasangan sink log file, penangkapan error global,
  pembersihan retensi saat startup.
- `lib/features/kiosk/data/crm/crm_api.dart` dan
  `lib/features/kiosk/data/crm/dio_transport.dart`: pencatatan kegagalan
  transport CRM.
- `docs/`: dokumentasi lokasi dan format log.
- Test unit untuk rotasi harian, retensi 7 hari, redaksi, dan fail-safe.
