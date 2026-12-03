# Proposal

## Why

Live face overlay saat ini menjalankan BlazeFace + EfficientNetB0 mask classifier setiap tick. Di Windows, inferensi masker memblokir UI thread sehingga preview freeze dan badge/box tidak pernah muncul. Sebelum mengganti arsitektur live, kita perlu membuktikan apakah model AIZOO face-mask (satu model, 260x260, MIT) bisa berjalan di Dart dengan latency dan akurasi yang layak.

## What Changes

Tahap ini adalah **spike/prototipe**, bukan penggantian UI live.

- Menambahkan model AIZOO `face_mask_detection.tflite` (MIT, ±4 MB, input 260x260, kelas `Mask` dan `NoMask`) sebagai asset.
- Menambahkan runner Dart untuk:
  - resize dan normalisasi frame ke 260x260;
  - anchor generation;
  - decode bounding box;
  - Non-Maximum Suppression (NMS);
  - mapping `Mask`/`NoMask` ke status lower-face.
- Menambahkan test unit untuk anchor, decode, NMS, dan mapping.
- Menambahkan benchmark/harness untuk mengukur latency model dan akurasi sampel.
- Mendokumentasikan sumber, lisensi, dan batasan model.
- **Tidak** mengubah live overlay, gate capture, atau UI pada tahap ini.

## Capabilities

### New Capabilities

Tidak ada. Perubahan ini hanya menambah model, runner, test, dan benchmark tanpa mengubah perilaku yang terlihat pengguna.

### Modified Capabilities

Tidak ada.

## Impact

- **Assets**: `assets/models/face_mask_detection.tflite` (±4 MB) dan dokumentasi model.
- **Code**: runner Dart baru untuk AIZOO, terpisah dari `FaceMonitor`.
- **Tests**: unit test anchor/decode/NMS/mapping dan benchmark.
- **Behavior**: tidak ada perubahan UI atau gate; integrasi live ditunda sampai hasil benchmark disetujui.
- **Risks**: decoding anchor/NMS harus benar, model lama perlu validasi akurasi, dan model hanya dua kelas tanpa landmark mata.
