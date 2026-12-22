# Tasks

## 1. File logger core

- [x] 1.1 Buat `lib/core/logging/kiosk_file_logger.dart` yang menulis baris bertimestamp ke `logs/kiosk-YYYY-MM-DD.log` (append) di `%LOCALAPPDATA%\AREA31 Kiosk\logs\` (Windows) atau `~/.local/share/AREA31 Kiosk/logs/` (Linux); verifikasi test unit membuat file hari ini dan menambah baris kedua tanpa menimpa.
- [x] 1.2 Tambahkan redaksi kunci sensitif (`password`, `username`, `authorization`, `token`, `secret`, `photo_data`, `credential`, `api_key`) dan pemotongan baris/body melebihi batas; verifikasi test unit nilai sensitif jadi `[REDACTED]` dan baris panjang `[TRUNCATED]`.
- [x] 1.3 Implementasikan retensi 7 hari: hapus `kiosk-YYYY-MM-DD.log` bertanggal lebih tua dari 7 hari saat pembersihan startup dan pergantian tanggal, sisakan file ≤7 hari; verifikasi test unit dengan file fixture tanggal lama/baru.
- [x] 1.4 Bungkus seluruh operasi I/O logger agar fail-safe (tidak melempar exception, tidak menghentikan alur); verifikasi test unit dengan direktori tidak dapat ditulis.

## 2. Wiring aplikasi dan CRM

- [x] 2.1 Sambungkan logger file di `lib/bootstrap.dart`: sink untuk `debugPrint`, logger error global (`FlutterError.onError`, `PlatformDispatcher.onError`), dan pembersihan log kedaluwarsa saat startup; verifikasi lewat test/inspeksi bahwa error memanggil logger file dan cleanup berjalan sekali saat start.
- [x] 2.2 Catat kegagalan transport CRM di `lib/features/kiosk/data/crm/dio_transport.dart` dan `lib/features/kiosk/data/crm/crm_api.dart` beserta URL, tipe error, durasi, dan status code; verifikasi test unit bahwa kegagalan koneksi/timeout menghasilkan baris log berisi URL dan tipe error, tanpa data sensitif.
- [x] 2.3 Dokumentasikan lokasi file log, format nama, redaksi, dan retensi 7 hari di `docs/` (mis. `docs/config.md` atau `docs/logging.md`); verifikasi dokumen menyebut lokasi Windows/Linux dan retensi.

## 3. Integration check

- [x] 3.1 Jalankan `fvm flutter analyze` (tanpa issue) dan seluruh `fvm flutter test --no-pub` (hijau) termasuk test logger baru.
- [x] 3.2 Uji manual singkat: jalankan aplikasi, munculkan error jaringan CRM, pastikan file `kiosk-YYYY-MM-DD.log` terbentuk berisi URL/tipe error; taruh file log bertanggal >7 hari lalu restart dan pastikan file itu terhapus.

## 4. Tombol buka log

- [x] 4.1 Tambahkan tombol `Buka File Log` di halaman konfigurasi yang membuka file log harian terbaru (atau folder log bila belum ada); verifikasi test unit opener dan widget test tombol/error.
- [x] 4.2 Dokumentasikan tombol buka log di `docs/logging.md` dan verifikasi isi dokumen menyebut tombol serta perilaku fallback folder.
