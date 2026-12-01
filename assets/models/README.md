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

## Runtime TFLite di Windows

`tflite_flutter` membutuhkan DLL native:

```
rebuild_flutter/blobs/libtensorflowlite_c-win.dll
```

Lihat `blobs/README.md`. Tanpa DLL, build tetap berjalan tetapi inferensi akan
gagal dengan `FaceDetectorUnavailableException`.
