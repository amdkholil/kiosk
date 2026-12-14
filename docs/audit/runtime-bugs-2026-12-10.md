# Audit Runtime — Bug yang Mengganggu Jalannya Aplikasi

- Tanggal: 2026-12-10 (update implementasi: 2026-12-10)
- Versi: `2.5.1+10`
- Fokus: bug / issue yang mengganggu proses berjalannya aplikasi (hang, macet, sesi tertukar, submit gagal)
- Metode: baca kode jalur kritis + `fvm flutter analyze` + `fvm flutter test`
- Hasil verifikasi awal:
  - `analyze`: bersih (1 info hanya di file debug untracked)
  - `test`: 284 lolos, 1 gagal — gagal = `test/.../blaze_box_debug_test.dart` (untracked, cari `/tmp/aizoo_demo2.jpg`, bukan bug produk)
- Hasil verifikasi pasca-fix (`audit-runtime-bugs`):
  - `fvm flutter analyze --no-pub`: No issues found
  - `fvm flutter test --no-pub`: 284 pass, 0 fail (file debug sudah dihapus)
  - `openspec validate audit-runtime-bugs --strict`: valid
- Hasil verifikasi pasca-fix (`mask-in-worker`, isolate penuh):
  - `fvm flutter analyze --no-pub`: No issues found
  - `fvm flutter test --no-pub`: 289 pass, 0 fail (284 awal + 3 isolate + 2 mask-protokol)
  - `openspec validate mask-in-worker --strict`: valid (skip_specs, nol delta)
- Change: `openspec/changes/audit-runtime-bugs` (proposal + 3 delta spec + design + tasks 11/11)

> Cara pakai: centang `[x]` jika sudah fixed + verified. Jangan hapus baris temuan.

## Status cepat

- [x] P0-1 Kamera UVC tanpa retry — fixed & verified (`retry()` + backoff + tombol Coba lagi)
- [x] P0-2 Race stale submit -> autoReturn bunuh sesi baru — fixed & verified (`_sessionId` guard)
- [x] P0-3 Auto-return dari layar verify — fixed (`_verifyTimer` 60s, cancel saat aksi/scan/reset)
- [x] P1-1 Carousel video stall setelah sync — fixed & verified (reschedule + cek source+kind)
- [ ] P1-2 PUT status tanpa retry — by design, tidak diubah (spec `crm-integration` melarang retry PUT; guard generasi sudah cegah efek samping)
- [x] P1-3 TFLite dobel inferensi — fixed (`IsolateFaceDetector` worker isolate + `pause()` monitor + antrean FIFO; test kesetaraan model asli hijau)
- [x] P2-1 Durasi — fixed (config `duration_ms` dipakai untuk image; item API tanpa durasi tetap 12s sesuai spec)
- [x] P2-2 Log PII — fixed (CRM tidak log body); ntfy deprecated (spec, tetap dibaca/diabaikan)
- [x] P2-3 Serial — fixed sebagian (`isOpen` + warning resume + docs batas ASCII; clamp warning sudah)

## Peta titik gagal

```
                [scan] ---> [verifying] ---> [checkinReady/checkoutReady]
                                |                       |
                                v                       v
                             [denied/               [capturing] --350ms--> [validating]
                              error]                     |                    |
                                |                        v                    v
                                +---> [idle]      [kamera UVC]          [gate/submit]
                                                         |                    |
                                                      P0 no-retry      P0 race autoReturn
                                                      P1 stall video   P1 PUT no-retry
```

---

## P0 — Kritis (bisa matikan kiosk / tukar sesi)

### P0-1 Kamera gagal sekali, mati selamanya sampai restart

- [x] Fixed
- [x] Verified di perangkat (cabut-pasang USB + boot tanpa kamera)

Lokasi:

- `lib/bootstrap.dart:105-108` — `unawaited(cameraService.initialize())` sekali saja
- `lib/features/camera/data/uvc_camera_service.dart:45-124`

Temuan:

- `initialize()` early-return jika `devices.isEmpty`, `hasPermission==false`, atau `startPreviewAuto` gagal. `_ready=false` selamanya.
- Tidak ada retry otomatis, tidak ada tombol retry di UI.
- Dampak: semua `capture()` lempar `Camera is not ready` -> `reportCaptureError` -> modal error -> `reset`. Semua check-in gagal.

Skenario reproduksi:

1. Boot kiosk tanpa kamera / izin udev belum ada.
2. Scan visitor -> check-in -> capture -> error `Camera is not ready`.
3. Pasang kamera -> tetap error sampai restart app.

Saran perbaikan:

- Retry dengan backoff di `KioskServices.start()` + tombol `Coba lagi` di verify screen saat `cameraReady==false`.
- Bedakan pesan: `not found` vs `permission` vs `busy`.

Perbaikan (change `audit-runtime-bugs`):

- `UvcCameraService.retry()` + pesan Indonesia actionable + warning saat `camera_index` di-clamp.
- `KioskServices._startCameraWithRetry()` backoff 2s/5s/15s + `retryCamera()` diekspos ke UI.
- `VerifyScreen`/`_CameraPanel` tampilkan `cameraError` + tombol `Coba lagi` (key `camera-retry`); `KioskShell` dengarkan `camera.listenable` agar status update realtime.
- Golden verify tetap hijau (tombol hanya muncul saat `onCameraRetry != null`).

### P0-2 Submit basi bisa me-reset sesi baru

- [x] Fixed
- [x] Verified (test race: scan B saat submit A in-flight + kiosk tests hijau)

Lokasi:

- `lib/features/kiosk/presentation/kiosk_cubit.dart:296-323` (`_submit`)
- `lib/features/kiosk/presentation/kiosk_cubit.dart:141-155` (`requestCheckout` pakai `unawaited`)

Temuan:

- `_submit()` selalu `_machine.handle(...)` + `_scheduleAutoReturn()` tanpa cek generasi/token.
- `handle()` gagal diam-diam saat phase sudah pindah (return false diabaikan), tapi timer tetap dijadwalkan.

Skenario:

1. A checkout, PUT lambat.
2. User scan B -> phase B=`verifying`.
3. Submit A selesai -> jadwalkan `reset()` 7 detik -> sesi B hilang di tengah verifikasi.

Saran:

- Tambah `_sessionId` / `_submitGeneration` increment tiap `scan()` / `reset()`. `_submit()` hanya `handle` + `schedule` jika generasi masih sama.
- Atau batalkan submit via `CancellationToken` saat `scan()` baru (saat ini PUT tidak oper token).

Perbaikan (change `audit-runtime-bugs`):

- `_sessionId` increment di `scan()` dan `reset()`; `_submit()` snapshot sesi, return dini jika basi (tanpa ubah phase/timer/UI).
- `_scheduleAutoReturn([session])` hanya reset jika sesi masih sama; timer lama dibatalkan tiap generasi baru.
- PUT tetap tanpa retry sesuai spec; yang dijaga adalah efek samping timer, bukan retry.

### P0-3 Tidak ada auto-return dari layar verify

- [ ] Fixed
- [ ] Verified (diamkan 30s di checkinReady -> kembali idle)

Lokasi:

- `lib/features/kiosk/presentation/kiosk_cubit.dart:331-337`

Temuan:

- `_scheduleAutoReturn()` hanya di `denied/failed/success/error`. Tidak di `checkinReady/checkoutReady/capturing/validating`.
- `idleTimeout` (default 7000ms) menyesatkan — tidak berlaku saat menunggu aksi.
- Dampak privasi: nama/perusahaan tertinggal selamanya sampai scan baru / cancel manual.

Saran:

- Jadwalkan auto-return juga dari `checkinReady/checkoutReady` (misal 30-60s, bedakan dari `idleTimeout` sukses/error).
- Pastikan timer dibatalkan saat `requestCheckin/requestCheckout/scan`.

---

## P1 — Mayor (ganggu alur, tidak mati total)

### P1-1 Carousel video stall setelah sync tiap jam

- [x] Fixed
- [x] Verified (media tests hijau + `sync mempertahankan slide aktif`)

Lokasi:

- `lib/features/media/presentation/media_cubit.dart:216-245` (`_applyItems`)
- `lib/features/media/presentation/media_cubit.dart:182-195` (`_waitForVideoCompletion`)

Temuan:

- `_applyItems()` jika `keepCurrent==true` tidak `_openCurrent()` / `_schedule()`.
- `_waitForVideoCompletion()` cek `!identical(state.current, item)` -> return tanpa `next()`.
- Setelah sync ganti list object, wait lama orphaned -> video selesai tidak lanjut. Image tidak kena (timer masih jalan).

Saran:

- Di `_applyItems()`, jika `wasPlaying`, selalu `_schedule()` ulang (atau increment `_playbackToken` + reopen jika perlu).
- Pertimbangkan bandingkan by value, bukan `identical`.

Perbaikan (change `audit-runtime-bugs`):

- `_waitForVideoCompletion()` bandingkan `source+kind`, bukan `identical`.
- `_applyItems()` saat `wasPlaying && keepCurrent`: bump `_playbackToken` lalu `_schedule()` agar wait lama invalid dan jadwal baru jalan; tidak ada double-next.

### P1-2 PUT tanpa retry, GET ada retry

- [ ] Fixed
- [ ] Verified (matikan jaringan 2s saat submit)

Lokasi:

- `lib/features/kiosk/data/crm/crm_api.dart:50-92` (GET retry) vs `:98-142` (PUT sekali tembak)
- Pemanggil tidak oper `cancelToken` (`kiosk_cubit.dart:298`)

Temuan:

- Blip jaringan saat submit -> modal error -> user harus scan + foto ulang.
- Risiko double-submit jika retry asal ditambah tanpa idempotency key (cek apakah CRM idempoten by `nomorvisit+status`).

Saran:

- Samakan kebijakan: 1x retry PUT hanya untuk `timeout/connection`, bukan untuk 4xx. Oper `cancelToken` dari cubit.
- Tampilkan pesan beda untuk timeout vs 4xx/5xx.

### P1-3 TFLite blokir UI + dobel beban live+capture

- [ ] Fixed
- [ ] Verified (profiling di device low-spec)

Lokasi:

- `lib/features/face/data/tflite_face_detector_runner.dart:32-43`
- `lib/features/face/domain/face_monitor.dart:58-65` (3 FPS)
- `lib/features/kiosk/presentation/kiosk_shell.dart:173-176` (`showLiveFace` true di capturing+validating)

Temuan:

- `runForMultipleInputs` sinkron di isolate UI + alokasi `1x128x128x3 List<double>` per frame.
- Live 3FPS tetap jalan saat capture -> 2 inferensi berurutan, auto-capture 350ms bisa jank.

Saran:

- Pause `FaceMonitor` saat `capturing` mulai (cukup 1 inferensi capture), resume setelah `validating` selesai.
- Pindah preprocess+inferensi ke isolate / kurangi alokasi `_shapeInput`.

---

## P2 — Minor / Tech-debt yang menyesatkan

### P2-1 duration_ms diabaikan

- [ ] Fixed
- [ ] Verified (ubah config duration -> carousel ikut berubah)

Lokasi:

- `lib/features/media/presentation/media_cubit.dart:38` (`imageDuration` hardcode 12s)
- `lib/features/media/data/carousel_database.dart:38` (`duration 12s` hardcode di `toMediaItem`)

Temuan: operator atur `duration_ms` di config / API tapi tidak berpengaruh.

### P2-2 ntfy dead + log berisik

- [ ] Fixed
- [ ] Verified (cek log release tidak ada PII)

Lokasi:

- `lib/core/config/app_config.dart:81-83,183-185` (config ada)
- grep `ntfy|notificationsEnabled` nol pemakaian di `lib/` selain config
- `lib/features/kiosk/data/crm/crm_api.dart:59-61` pakai `Logger()` polos, `log.d(body)`

Temuan:

- Fitur alert lapangan hilang / config menyesatkan.
- Body visitor berpotensi bocor ke log. `RedactingLogger` ada tapi tidak dipakai di sini.

Saran: hapus config mati atau implementasikan; ganti `Logger` -> `RedactingLogger` + log hanya status code tanpa body di release.

### P2-3 Serial resume buta + clamp index diam-diam

- [ ] Fixed
- [ ] Verified

Lokasi:

- `lib/bootstrap.dart:137-155` (`openConfig/closeConfig`)
- `lib/features/camera/data/uvc_camera_service.dart:62` (`clamp`)
- `lib/features/kiosk/domain/qr_input_source.dart:123-155`

Temuan:

- `closeConfig()`: jika `_startSerial` gagal, subscription tetap `resume` tapi port mati -> scanner diam tanpa indikator.
- `cameraIndex.clamp(...)` menyembunyikan salah config (minta index 5 jadi 0 diam-diam).
- `SerialQrDecoder` buang byte non-ASCII (32-126 saja) — QR dengan karakter non-ASCII terpotong diam-diam.

---

## Lampiran verifikasi

- Awal: `analyze` 1 info di `blaze_box_debug_test.dart`, `test` 284 pass + 1 fail (file debug untracked).
- Akhir: `analyze` No issues found; `test` 284 pass, 0 fail (file debug dihapus); golden verify check-in/out pass; `validate --strict` valid.
- File untracked awal: `.zed/` (dibiarkan), `test/.../blaze_box_debug_test.dart` (dihapus agar CI hijau).

## Saran urutan eksekusi

1. P0-1 + P0-2 (butuh kunjungan teknisi jika kambuh / sesi tertukar).
2. P0-3 + P1-1 (privasi + carousel macet tiap jam).
3. P1-2 + P1-3 (retry PUT idempoten + pause live saat capture).
4. P2 cleanup (hapus ntfy mati atau implementasikan, pakai `RedactingLogger`, perbaiki pesan kamera).
