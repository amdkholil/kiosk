# Design

## Context

Aplikasi saat ini hanya menulis log ke stdout/stderr lewat `debugPrint`, `Logger()`
di `CrmApi`, dan `RedactingLogger` yang sink default-nya kosong. Build Windows
release adalah aplikasi `WIN32` tanpa console saat dijalankan dari shortcut,
sehingga output hilang. Tidak ada file log maupun retensi.

## Goals / Non-Goals

**Goals:**
- File log harian persisten di direktori yang sejajar dengan config.
- Retensi 7 hari otomatis saat startup dan pergantian hari.
- Redaksi nilai sensitif dan pembatasan panjang baris.
- Logging fail-safe, tidak pernah mengganggu alur kiosk.
- Kegagalan transport CRM tercatat dengan konteks yang cukup untuk diagnosis.

**Non-Goals:**
- Tidak ada setting config baru; logging file selalu aktif.
- Tidak mengubah penanganan error atau UI modal yang sudah ada.
- Tidak menambah dependensi eksternal baru.
- Tidak mengirim log ke server/telemetri.

## Decisions

- **Modul `lib/core/logging/kiosk_file_logger.dart`** (baru) menjadi sink file
  tunggal; API `write(level, message)` dengan penanggalan lokal
  `YYYY-MM-DD HH:mm:ss.SSS`. Folder log ditentukan dari lokasi config
  (`%LOCALAPPDATA%\AREA31 Kiosk\logs\` di Windows, `~/.local/share/AREA31 Kiosk/logs/`
  di Linux) agar konsisten dengan lokasi `kiosk_config.json`, tanpa menambah
  `path_provider` di jalur kritis.
- **Satu file per hari**, nama `kiosk-YYYY-MM-DD.log`, mode append. Saat
  tanggal berganti, logger menutup dan membuka file baru lalu menjalankan
  pembersihan retensi.
- **Retensi berbasis tanggal pada nama file**: hapus file `kiosk-*.log` yang
  tanggalnya lebih tua dari 7 hari; file yang gagal diparsing nama tanggalnya
  diabaikan. Pembersihan berjalan sekali saat startup (dipanggil dari
  `bootstrap.dart`) dan saat pergantian tanggal di logger. Alternatif memakai
  mtime ditolak karena bisa salah setelah restore/copy folder.
- **Redaksi di logger**: kunci sensitif (`password`, `username`,
  `authorization`, `token`, `secret`, `photo_data`, `credential`, `api_key`)
  diganti `[REDACTED]`; nilai/body melebihi batas (mis. 2048 karakter) dipotong
  dengan penanda `[TRUNCATED]`. Pola redaksi mengikuti `RedactingLogger`.
- **Sambungan**: `bootstrap.dart` memasang sink file untuk `debugPrint` dan
  error tak tertangkap (`FlutterError.onError`, `PlatformDispatcher.onError`),
  serta membersihkan log kedaluwarsa saat start; `crm_api.dart` dan
  `dio_transport.dart` mencatat URL, tipe transport error, durasi, dan status
  code ke logger file saat permintaan gagal. Baris debug `log.d(response.body)`
  yang ada tetap di console, tetapi yang masuk file diredaksi/dipotong.
- **Fail-safe**: semua operasi I/O logger dibungkus try/catch dan tidak
  melempar exception ke pemanggil; kegagalan file hanya diabaikan (opsional
  `debugPrint` sekali agar tidak membanjiri console).

## Risks / Trade-offs

- [I/O file di main isolate bisa menambah latensi] → tulis hanya peristiwa log
  penting; operasi kecil dan sinkron; kegagalan diabaikan.
- [Log berisi data pengunjung] → redaksi kunci sensitif dan pemotongan body
  sebelum ditulis; tidak menulis rahasia.
- [Disk penuh / izin ditolak] → fail-safe, aplikasi tetap jalan; file lama
  tetap dibersihkan saat bisa.
- [Zona waktu salah di Windows] → penanggalan file memakai waktu lokal;
  retensi tetap berbasis tanggal dan hanya menghapus yang jelas lebih tua.
