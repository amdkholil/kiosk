# Model

## `face_detection_short_range.tflite`

- **Sumber**: MediaPipe BlazeFace short-range
  (`https://storage.googleapis.com/mediapipe-assets/face_detection_short_range.tflite`)
- **Lisensi**: Apache-2.0 (model MediaPipe)
- **Input**: `[1, 128, 128, 3]` float32, dinormalisasi ke `[-1, 1]`
- **Output**:
  - `regressors` `[1, 896, 16]`
  - `classificators` `[1, 896, 1]`
- **Dipakai oleh**: `TfliteFaceDetector` (`lib/platform/face/`)
- **Post-processing**: `BlazeFacePostProcessor` (`lib/domain/face/`)

Model ini hanya mendeteksi wajah dan 6 keypoint (mata, hidung, mulut, telinga).
Model masker/lower-face belum disertakan; sampai model itu ditambahkan, gate
memberi **peringatan** (bukan blokir) untuk kriteria masker.

## `face_mask_detection.tflite`

- **Sumber**: [`AIZOOTech/FaceMaskDetection`](https://github.com/AIZOOTech/FaceMaskDetection) (`models/face_mask_detection.tflite`)
- **Lisensi**: MIT
- **Ukuran**: 4.060.180 byte
- **SHA-256**: `d2347acf155858681619bc009368f730288aa0447d2c97209be4a26d9be4e928`
- **Input**: `[1, 260, 260, 3]` float32, normalisasi `pixel / 255`
- **Kelas**: `0 = Mask`, `1 = NoMask`
- **Dipakai oleh**: spike `live-face-mask-aizoo` (`lib/features/face/data/`)

Model ini mendeteksi wajah sekaligus status masker dalam satu inference.
Batasan: hanya dua kelas (tidak ada `Mask Incorrect`) dan tidak menghasilkan
landmark mata.

## Runtime TFLite di Windows

`tflite_flutter` membutuhkan DLL native:

```
rebuild_flutter/blobs/libtensorflowlite_c-win.dll
```

Lihat `blobs/README.md`. Tanpa DLL, build tetap berjalan tetapi inferensi akan
gagal dengan `FaceDetectorUnavailableException`.
