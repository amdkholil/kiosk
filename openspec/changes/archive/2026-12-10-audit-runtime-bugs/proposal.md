# Proposal

## Why

Audit runtime 2026-12-10 menemukan dua kegagalan yang bisa menghentikan kiosk di lapangan sampai teknisi datang: (1) kamera UVC gagal sekali lalu mati selamanya tanpa retry, semua check-in gagal; (2) submit CRM yang lambat menjadwalkan auto-return yang menghapus sesi visitor berikutnya. Ditambah satu macet carousel: video stall setelah sync tiap jam. Ketiganya mengganggu proses berjalan, bukan sekadar tech-debt.

## What Changes

- Kamera: tambah retry otomatis inisialisasi + UI `Coba lagi` saat `cameraReady==false`; bedakan pesan `not found` vs `permission` vs `busy`. Tidak mengubah fallback demo di non-Windows/Linux.
- Sesi: submit basi (PUT selesai setelah scan baru) MUST NOT mengubah phase dan MUST NOT menjadwalkan auto-return untuk sesi baru. Berlaku untuk check-in dan check-out.
- Carousel: sync background MUST NOT menghentikan slide video yang sedang diputar; setelah `_applyItems` dengan item yang sama, jadwal video dilanjutkan.
- Tidak mengubah: kontrak PUT tetap tanpa retry otomatis (sesuai `crm-integration`), durasi image 12 detik tetap (sesuai `kiosk-carousel`), auto-return tetap hanya untuk `success/denied/error` kecuali diputuskan terpisah.

## Capabilities

### New Capabilities

- (tidak ada — ini perbaikan perilaku yang sudah ada)

### Modified Capabilities

- `kiosk-runtime`: Inisialisasi kamera — dari sekali coba menjadi retry + aksi manual; pesan error dibedakan.
- `visitor-checkin`: Hasil scan lama tidak menimpa scan terbaru — diperluas ke submit basi + timer auto-return per generasi sesi.
- `kiosk-carousel`: Jadwal sinkronisasi per jam — dipertegas tanpa menghentikan slide yang sedang tampil (video lanjut setelah apply).

## Impact

- Kode: `lib/bootstrap.dart` (`KioskServices.start`), `lib/features/camera/data/uvc_camera_service.dart`, `lib/features/kiosk/presentation/kiosk_cubit.dart` (`_submit`, `_sessionGeneration`), `lib/features/media/presentation/media_cubit.dart` (`_applyItems`, `_waitForVideoCompletion`), `lib/features/kiosk/presentation/verify/verify_screen.dart` (tombol retry kamera).
- Test: tambah test cubit race + media sync-during-video + UVC retry; `test/.../blaze_box_debug_test.dart` untracked disarankan dihapus agar CI hijau.
- Docs: `docs/audit/runtime-bugs-2026-12-10.md` jadi acuan status; tidak ada perubahan API/DB schema.
