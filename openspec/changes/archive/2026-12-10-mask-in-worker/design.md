# Design

## Context

Lihat `proposal.md`. Hari ini `CaptureFlow.submitCapture` menerima `CameraCapture` (JPEG bytes + gray jadi) lalu: `detector.detect(gray)` di worker, `img.decodeImage` + `getBytes` di main, `classifyRgb` (crop/resize/invoke) di main. JPEG didecode dua kali di main (sekali di `UvcCameraService._decodeGray`, sekali di sini).

## Goals / Non-Goals

Goals: main isolate di jalur capture tinggal kirim + tunggu (~5ms); satu decode; urutan detect-lalu-mask tanpa round-trip.
Non-Goals: tidak ubah ambang, label, atau mapping visibility; tidak sentuh loop live (tetap tanpa mask); tidak pindah eye contrast / base64.

## Decisions

1. Payload worker jadi JPEG bytes, bukan gray. Worker: `img.decodeImage` sekali → gray untuk BlazeFace (letterbox+preprocess+invoke+NMS persis seperti sekarang) + RGB untuk mask. `image` murni Dart, aman di isolate.
2. Mask di worker meniru `TfliteLowerFaceClassifier.classifyRgb`: crop box+margin 0.2, resize 224 linear, susun input sesuai tipe tensor (uint8 vs float), `run`, argmax, threshold 0.6 → balas `{label, confidence}` atau `{visibilityNull: true}` saat crop terlalu kecil / confidence rendah / error. Main petakan ke `LowerFaceClassification` via kode yang ada.
3. Model mask dimuat seperti model BlazeFace: bytes via `rootBundle` di main, `TransferableTypedData` ke worker, `Interpreter.fromBuffer` di worker saat init (pesan init bertambah satu field).
4. Antrean FIFO dan timeout 10s yang sudah ada dipakai ulang tanpa perubahan; request capture dan live tetap serial di satu worker.
5. Fallback berlapis: spawn gagal → perilaku hari ini (BlazeFace worker? tidak — fallback penuh ke runner langsung + classifier langsung). Mask error di worker → visibility null, sama seperti `catch (_)` hari ini.
6. `CameraCapture.gray` tetap ada untuk kompatibilitas (live path / test), tapi capture flow tidak lagi memakainya untuk mask.

## Risks / Trade-offs

- [Decode JPEG di worker gagal] → worker balas error; main fallback ke observasi tanpa wajah? Tidak — samakan perilaku hari ini: `FaceDetectorUnavailableException` hanya untuk model/detektor, decode gagal → NO FACE? Hari ini decode gagal di main melempar ke `reportCaptureError`. Putuskan: worker balas `{error}` → main lempar `FaceDetectorUnavailableException` agar pesan konsisten.
- [Dua interpreter ~RAM] → beberapa MB; kiosk dedicated, dapat diterima.
- [Duplikasi logika crop/resize] → terima duplikasi kecil dengan test kesetaraan; alternatif refactor classifier agar intinya bisa dipakai dua sisi ditolak karena API tensor-nya terikat interpreter main.

## Migration Plan

- Rollback: `CaptureFlow` kembali decode di main + classifier langsung (revert 1 file + protokol). Tidak ada migrasi DB/config.
