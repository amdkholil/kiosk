# Proposal

## Why

Inferensi BlazeFace (preprocess 128x128 + `runForMultipleInputs` + NMS decode) berjalan sinkron di UI isolate setiap frame live (3 FPS) dan setiap capture. Di perangkat kiosk low-spec ini memblokir frame dan menambah jank pada auto-capture 350ms. Perilaku teramati tidak berubah — hanya thread eksekusi.

## What Changes

- Worker isolate khusus inferensi TFLite dengan interpreter miliknya sendiri (dibuat di dalam worker dari `modelAsset`).
- Protokol request/response via `SendPort`: main kirim `{pixels, width, height}` sebagai `TransferableTypedData`, worker balas face list terpilih (box+keypoint+score, sudah letterbox-mapped) atau kosong.
- Antrean serial di sisi main: request bersamaan (live + capture) dilayani FIFO, tidak overlap di interpreter.
- Fallback: jika spawn isolate gagal, pakai runner langsung (perilaku lama).
- Preprocess (letterbox+normalize) dan postprocess (NMS decode) pindah ke worker; eye-contrast tetap di main (butuh GrayImage penuh, murah).

## Capabilities

### New Capabilities

- (tidak ada — refactor performa murni)

### Modified Capabilities

- (tidak ada — tidak ada perubahan perilaku spec-level; `skip_specs: true`)

## Impact

- Kode baru: `lib/features/face/data/isolate_face_detector_runner.dart` (+ protokol).
- Diubah: `lib/bootstrap.dart` (rakit runner isolate; demo tetap langsung), `lib/features/face/data/tflite_face_detector.dart` (terima runner apa pun — tanpa ubah).
- Test: unit worker (model asli, timeout), antrean serial, fallback.
- Risiko: spawn isolate ~100-300ms pertama; diatasi dengan `load()` saat startup (sudah ada `_ensureLoaded`).
