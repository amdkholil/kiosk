# Proposal

## Why

Sisa audit runtime (docs/audit/runtime-bugs-2026-12-10.md) masih menyisakan 1 risiko privasi (layar verify bisa tertinggal selamanya) dan 4 tech-debt yang menyesatkan (TFLite jank, konflik durasi 12s vs duration_ms, config ntfy mati, log PII + serial buta). Change sebelumnya (`2026-12-10-audit-runtime-bugs`) sudah menutup P0-1/P0-2/P1-1.

## What Changes

- Verify: tambah auto-return 60 detik dari `checkinReady/checkoutReady` (beda dari `idleTimeout` sukses/error), timer dibatalkan saat aksi/scan baru. Cegah data visitor tertinggal.
- Live face: pause `FaceMonitor` saat `capturing` dimulai, resume setelah `validating` selesai (hemat 1 inferensi, kurangi jank 350ms).
- Durasi: tegaskan `welcome_media` config memakai `duration_ms`; item carousel API tanpa durasi tetap 12 detik. Hilangkan konflik `kiosk-runtime` vs `kiosk-carousel`.
- Ntfy/log: tandai `notifications_enabled/ntfy_*` deprecated di config (tetap dibaca, diabaikan) + ganti `Logger` di `CrmApi` menjadi redacted (tanpa body, tanpa PII).
- Serial: indikator `scanner terakhir aktif` di log saat resume gagal + dokumentasikan batasan non-ASCII decoder.

## Capabilities

### New Capabilities

- (tidak ada)

### Modified Capabilities

- `visitor-checkin`: tambah auto-return dari layar verify (privasi).
- `live-face-overlay`: pause saat capturing.
- `kiosk-carousel`: klarifikasi durasi 12 detik khusus item API.
- `kiosk-runtime`: klarifikasi durasi config + penegakan redaksi log (tanpa body).
- `kiosk-configuration`: tandai ntfy deprecated.
- `manual-code-entry`: dokumentasikan resume-gagal + batas non-ASCII serial.

## Impact

- Kode: `kiosk_cubit.dart` (timer verify), `face_monitor`/`kiosk_shell` (pause/resume), `media_cubit`/`carousel_database` (durasi), `crm_api.dart` (redacted log), `app_config.dart` (deprecate ntfy), `qr_input_source.dart` (docs/komentar).
- Test: cubit timer, monitor pause, media duration, config deprecation, serial decoder.
- Tidak ada migrasi DB; config lama dengan ntfy tetap valid (diabaikan dengan warning).
