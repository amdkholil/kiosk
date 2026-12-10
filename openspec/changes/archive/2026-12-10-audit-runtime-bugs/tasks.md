# Tasks

## 1. Kamera retry + pesan actionable

- [x] 1.1 Tambah `retry()` + bedakan pesan di `UvcCameraService` dan verifikasi `fvm flutter test test/features/camera` hijau
- [x] 1.2 Tambah retry backoff + tombol `Coba lagi` di verify screen dan verifikasi manual cabut-pasang USB pulih tanpa restart
- [x] 1.3 Tambah log warning saat `camera_index` di-clamp dan verifikasi `fvm flutter analyze` bersih

## 2. Guard generasi submit/autoReturn

- [x] 2.1 Tambah `_sessionId` di `KioskCubit`, guard di `_submit()` + batalkan timer lama, verifikasi test race baru `scan B saat submit A` hijau
- [x] 2.2 Pastikan `reset()`/`scan()` increment generasi + cancel token GET, verifikasi `fvm flutter test test/features/kiosk` hijau
- [x] 2.3 Update `docs/audit/runtime-bugs-2026-12-10.md` centang P0-2 dan verifikasi file ada

## 3. Carousel video tidak stall

- [x] 3.1 Perbaiki `_applyItems()` selalu reschedule saat `wasPlaying` + samakan cek identitas by `source+kind`, verifikasi test `sync-during-video` hijau
- [x] 3.2 Tambah test image-timer tetap jalan setelah sync dan verifikasi `fvm flutter test test/features/media` hijau

## 4. Integrasi + bersih-bersih

- [x] 4.1 Hapus `test/.../blaze_box_debug_test.dart` untracked dan verifikasi `fvm flutter test` 100% hijau
- [x] 4.2 Jalankan `fvm flutter analyze` + golden test dan verifikasi tidak ada diff tak disengaja
- [x] 4.3 Jalankan `openspec validate --change audit-runtime-bugs --strict` dan verifikasi lolos sebelum apply
