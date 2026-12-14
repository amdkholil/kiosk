# Proposal

## Why

Jalur capture Check In masih membakar 200-400ms main isolate: decode JPEG kedua + invoke mask classifier (TFLite kedua) berjalan di UI thread tepat saat user menunggu hasil validasi. Worker BlazeFace sudah ada — mask sebaiknya ikut ke sana agar capture praktis tidak freeze.

## What Changes

- Protokol `IsolateFaceDetector` bertambah: main kirim JPEG bytes sekali (`TransferableTypedData`, ~50-100KB — lebih kecil dari gray 307KB hari ini); worker decode sekali lalu turunkan gray (BlazeFace) + RGB (mask) dari hasil yang sama.
- Worker menjalankan berurutan: letterbox + BlazeFace + pilih wajah terbesar, lalu crop box + resize 224 + mask invoke + argmax; balas box, keypoints, score, label, confidence.
- `CaptureFlow` berhenti decode di main; teruskan JPEG bytes, terima observasi lengkap. Mapping label->visibility, eye contrast, dan base64 tetap di main.
- `TfliteLowerFaceClassifier` dipertahankan sebagai fallback + dipakai test yang ada.
- Kegagalan mask di worker berperilaku sama seperti hari ini: visibility null → gate memberi peringatan, bukan error.

## Capabilities

### New Capabilities

- (tidak ada — refactor performa)

### Modified Capabilities

- (tidak ada — tidak ada perubahan perilaku spec-level; `skip_specs: true`)

## Impact

- Kode: `isolate_face_detector.dart` (protokol + interpreter mask kedua), `capture_flow.dart` (teruskan JPEG, hapus decode main), test kesetaraan + kasus masker.
- Tidak ada migrasi DB/config; RAM worker bertambah beberapa MB (interpreter kedua).
