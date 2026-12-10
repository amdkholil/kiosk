# Design

## Context

Lihat `proposal.md`. `TfliteFaceDetectorRunner.run()` sinkron di main isolate; `TfliteFaceDetector` panggil via `_ensureLoaded` + `_preprocess` + `run` + `BlazeFacePostProcessor.decode`. `Interpreter` tflite tidak dapat dikirim antar isolate, jadi worker membuat instansnya sendiri.

## Goals / Non-Goals

Goals: UI tidak diblokir inferensi; live+capture aman bersamaan via antrean.
Non-Goals: tidak ubah ambang/model/postprocess; tidak pindah eye-contrast & mask classifier.

## Decisions

1. Worker isolate long-lived (bukan `compute` per frame — load model per frame terlalu mahal). Entry point top-level `_faceWorker(SendPort)`, init terima `modelAsset`, balas `inputSize`.
2. Pesan hanya tipe kirim-antar-isolate: `TransferableTypedData` untuk piksel, `Map<String, Object?>` untuk hasil. Custom class tidak dikirim mentah.
3. Worker kerjakan: letterbox layout + preprocess + invoke + NMS decode + pilih wajah terbesar + map ke koordinat ternormalisasi. Main terima `{score, box[4], keypoints[4][2]}` lalu bangun `FaceObservation` + eye contrast seperti sekarang.
4. Serialisasi request: `Future` chain (`_tail`) di runner main-side; tiap `run()` antre. Timeout 10s per request agar worker macet tidak gantung UI selamanya (lempar `FaceDetectorUnavailableException` via detector).
5. Fallback: jika `Isolate.spawn` throw, pakai `TfliteFaceDetectorRunner` langsung dan catat debugPrint. `dispose()` kill isolate + dispose fallback bila ada.
6. `TfliteFaceDetector` tidak diubah (menerima `FaceDetectorRunner` apa pun); bootstrap memilih `IsolateFaceDetectorRunner(modelAsset: ...)` untuk non-demo, demo tetap `DemoFaceDetector`.

## Risks / Trade-offs

- [Spawn gagal di device terkunci] → fallback runner langsung, perilaku lama.
- [Worker crash tengah jalan] → request pending gagal dengan error jelas; monitor/capture tampilkan NO FACE/error seperti biasa, inisialisasi ulang saat `load()` berikutnya.
- [Transfer cost 640x480 gray (~300KB)] → `TransferableTypedData` zero-copy; jauh lebih murah dari jank.
- [Test butuh model asli] → pakai model di `assets/models`, skip jika file tidak ada di CI.

## Migration Plan

- Rollback: satu baris di bootstrap kembali ke `TfliteFaceDetectorRunner`. Tidak ada migrasi DB/config.
