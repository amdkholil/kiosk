# Design

## Context

Lihat `proposal.md` untuk motivasi. Kondisi saat ini:
- `KioskServices.start()` panggil `cameraService.initialize()` sekali via `unawaited`, gagal = `_ready=false` selamanya (`uvc_camera_service.dart:45-124`).
- `KioskCubit._submit()` tanpa generasi: `handle()` diabaikan tapi `_scheduleAutoReturn()` tetap jalan (`kiosk_cubit.dart:296-323`), timer tunggal `_autoReturnTimer`.
- `MediaCubit._applyItems()` tidak reschedule saat `keepCurrent`, `identical` gagalkan `_waitForVideoCompletion` (`media_cubit.dart:216-245,182-195`).
- Batasan: PUT tetap tanpa retry (sesuai `crm-integration`), image 12 detik tetap (sesuai `kiosk-carousel`).

## Goals / Non-Goals

Goals:
- Kamera pulih tanpa restart; pesan error actionable.
- Submit basi tidak merusak sesi baru.
- Video tidak stall setelah sync.

Non-Goals:
- Tidak ubah retry PUT, durasi image, atau tambah auto-return dari `checkinReady` (tetap sesuai spec, dibahas terpisah).
- Tidak pindah inferensi ke isolate pada change ini (cukup pause live saat capture jika murah).

## Decisions

1. Generasi sesi di `KioskCubit` (`_sessionId++` tiap `scan()`/`reset()`; snapshot di awal `_submit`, cek sebelum `handle`+`schedule`).
   - Alternatif: CancelToken untuk PUT — ditolak karena PUT yang sudah sampai server tidak bisa dibatalkan aman; guard generasi lebih aman + tetap log hasil basi.
2. Retry kamera di composition root: loop `initialize()` dengan backoff 2s/5s/15s + tombol `Coba lagi` panggil ulang; `UvcCameraService` tambah `retry()` yang panggil `initialize()` jika belum ready dan belum disposed.
   - Alternatif: retry di dalam `UvcCameraService` sendiri — ditolak agar lifecycle tetap milik caller dan mudah di-test.
3. Bedakan error UVC: petakan `noDevice/access/busy/timeout` ke pesan Indonesia + arahan udev; `clamp camera_index` tetap tapi log warning saat clamp terjadi.
   - Alternatif: throw saat index invalid — ditolak, akan crash kiosk lapangan.
4. Media: di `_applyItems()`, jika `wasPlaying`, selalu `_schedule()` ulang; ganti cek `identical` menjadi banding `source+kind` + simpan `_playbackToken` baru saat reopen.
   - Alternatif: increment token tiap apply — ditolak karena memutus wait yang masih valid; cukup reschedule.

## Risks / Trade-offs

- [Retry kamera tiap 5s boros USB/log] → hanya retry 3x backoff lalu mode pasif + tombol manual; log hanya saat berubah.
- [Guard generasi menyembunyikan error PUT basi] → tetap log warning + metric, tapi jangan ubah UI sesi baru.
- [Reschedule video dobel-timer] → `_cancelTimer()` dulu, single `_timer`; test `sync-during-video` wajib hijau.
- [Pause FaceMonitor saat capturing mengubah badge] → badge tetap tampilkan frame terakhir, bukan `NO FACE` palsu.

## Migration Plan

- Deploy bertahap ke 1 unit: cabut-pasang USB, scan-cepat-dua-kali, putar video lewati jam. Rollback: revert change ini, tidak ada migrasi DB.
- Hapus `test/.../blaze_box_debug_test.dart` untracked agar CI hijau sebelum merge.

## Open Questions

- Interval retry ideal di lapangan (2s vs 5s) — bisa tuning tanpa ubah spec/tasks.
- Apakah perlu auto-return dari `checkinReady` 30-60s untuk privasi? Keluar scope change ini, butuh spec `visitor-checkin` terpisah.
