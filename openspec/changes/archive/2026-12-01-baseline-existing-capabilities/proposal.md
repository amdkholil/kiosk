# Proposal

## Why

Project `rebuild_flutter` sudah memiliki alur kiosk yang berjalan, tetapi belum memiliki spec utama di `openspec/specs/`. Tanpa spec baseline, perilaku yang sudah ada tidak punya kontrak tertulis, sehingga perubahan berikutnya sulit dibedakan antara perbaikan, perubahan perilaku, atau regresi.

## What Changes

- Menetapkan spec baseline untuk perilaku yang **sudah berjalan** di kode saat ini, bukan merancang fitur baru.
- Membuat capability spec untuk alur check-in/check-out, integrasi CRM, gate visibilitas wajah, konfigurasi, input kode manual, runtime kiosk, dan installer Windows.
- Menjadikan hasil implementasi saat ini sebagai acuan untuk perubahan berikutnya; delta perilaku nanti harus melalui change baru.
- Tidak ada perubahan kode aplikasi, konfigurasi produksi, API CRM, atau installer pada change ini.

## Capabilities

### New Capabilities

- `visitor-checkin`: alur scan kode, keputusan check-in/check-out, state machine, dan kembali otomatis ke idle.
- `crm-integration`: kontrak `GET` detail pengunjung dan `PUT` status ke CRM, autentikasi, retry, timeout, pembatalan, dan pemetaan error.
- `face-visibility-gate`: evaluasi wajah, mata, dan lower face, ambang batas, voting multi-frame, peringatan, override, dan mode bayangan.
- `kiosk-configuration`: pemuatan JSON, default, validasi startup, lokasi file config, dan pemetaan dari `kiosk.ini`.
- `manual-code-entry`: input kode tersembunyi untuk scanner HID dan input terlihat untuk pengujian tanpa scanner.
- `kiosk-runtime`: kamera dan capture, pemilihan layanan demo, tampilan 768x1366, media/audio, fullscreen, dan penutupan aplikasi.
- `windows-installer`: wizard konfigurasi, install/upgrade/uninstall, shortcut dan autostart, artifact CI, serta penanganan config perangkat.

### Modified Capabilities

Tidak ada. Belum ada spec utama yang berubah.

## Impact

- **Specs**: tujuh capability baru di `openspec/specs/`.
- **Code**: tidak ada perubahan.
- **APIs**: kontrak CRM yang ada didokumentasikan, bukan diubah.
- **Config**: skema dan default yang ada didokumentasikan, bukan diubah.
- **Deployment**: perilaku installer dan CI yang ada didokumentasikan, bukan diubah.
- **Risks**: spec baseline dapat menangkap bug atau perilaku yang belum diinginkan sebagai "kontrak"; hal ini disengaja agar perbedaannya terlihat dan dapat diperbaiki lewat change terpisah.
