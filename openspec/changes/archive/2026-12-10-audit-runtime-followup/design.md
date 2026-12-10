# Design

## Context

Lihat `proposal.md`. Change sebelumnya menutup P0-1/P0-2/P1-1. Sisa: timer verify 60s, pause monitor saat capturing, konflik durasi, ntfy mati, log PII, serial resume buta.

## Goals / Non-Goals

Goals: privasi verify, hemat 1 inferensi saat capture, durasi konsisten, log aman, config jujur.
Non-Goals: tidak pindah inferensi ke isolate; tidak implementasikan ntfy (deprecated saja).

## Decisions

1. Timer verify 60s terpisah dari `idleTimeout`: `_verifyTimer` di cubit, start saat masuk `checkinReady/checkoutReady`, cancel saat aksi/scan/capturing. Alternatif: pakai ulang `_autoReturnTimer` — ditolak agar timeout sukses/error tetap 7s.
2. Pause monitor: `KioskShell` panggil `faceMonitor.stop()` saat phase `capturing`, `start()` lagi setelah `validating` (atau saat kembali ke ready). Tampilkan hasil terakhir (jangan reset ke NO FACE palsu — perlu flag `pause` vs `stop`? minimal: stop tanpa `_setState(NO FACE)`, tambahkan `pause()` yang tidak reset state).
3. Durasi: `CarouselRecord.toMediaItem()` bawa `duration` dari config? API tidak punya durasi — putuskan: API items 12s, config `welcome_media` pakai `duration_ms` (sudah ada di model). `MediaCubit._openCurrent`/`_schedule` pakai `item.duration` bukan konstanta untuk image. Perlu ubah `MediaCubit.imageDuration` menjadi fallback saja.
4. Ntfy: pertahankan field di `AppConfig` + warning `deprecated` saat dibaca; jangan hapus agar config lama valid.
5. Log: `CrmApi` pakai `RedactingLogger` (atau hapus `log.d(body)`), catat url+status saja.
6. Serial: tambah `lastError` di `SerialQrInputSource` + log warning di `KioskServices.closeConfig` jika start gagal.

## Risks / Trade-offs

- [Timer 60s vs scan baru] → cancel di `scan()`/`reset()`/aksi.
- [Pause monitor vs badge] → butuh `pause()` tanpa reset state; jika sulit, biarkan stop+restart (badge NO FACE sesaat, masih informatif).
- [Durasi config < API 12s] → ubah perilaku image config; golden tidak terpengaruh (idle golden pakai 1 media? cek).

## Migration Plan

- Rollback per area (revert file terkait). Tidak ada migrasi DB/config wajib.
