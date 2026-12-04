# Proposal

## Why

Layar verifikasi saat ini hanya menampilkan badge statis `FACE CHECK` dan oval panduan; pengunjung tidak tahu apakah wajahnya terdeteksi, terhalang, atau tidak terlihat. Deteksi wajah juga baru berjalan sekali saat capture, sehingga umpan balik datang terlambat. Kamera Windows belum menyediakan frame stream untuk deteksi live.

## What Changes

- Menambahkan overlay wajah live di layar verifikasi:
  - badge kanan atas berbahasa Inggris: `FACE OK`, `FACE COVERED`, atau `NO FACE`;
  - bounding box yang mengikuti wajah.
- Menjalankan analisis frame terbaru maksimal **3 FPS**; frame lama dibuang dan inferensi tidak ditumpuk.
- Menambahkan model masker/lower-face `face_mask.tflite` (EfficientNetB0, 224x224 RGB, 3 kelas) untuk menghasilkan `lowerFaceVisibility` yang nyata.
- Memigrasikan backend kamera Windows dari `camera_windows` ke `flutter_ffi_uvc` agar Windows dan Linux memakai sumber frame yang sama (`copyLatestFrame`).
- Mempertahankan capture/gate check-in dan check-out yang sudah ada; overlay live bersifat informatif, keputusan final tetap dari gate capture.
- Tidak mengubah endpoint CRM, alur state kiosk, atau layout utama selain area kamera.

## Capabilities

### New Capabilities

- `live-face-overlay`: status wajah live 3 FPS, bounding box, dan aturan tampilan badge di layar verifikasi.

### Modified Capabilities

- `face-visibility-gate`: menambahkan klasifikasi masker/lower-face yang memetakan output model ke `lowerFaceVisibility`.

Catatan: migrasi backend Windows ke UVC tidak mengubah perilaku yang terlihat (tetap kamera asli), jadi tidak ada perubahan requirement `kiosk-runtime`; itu keputusan implementasi di `design.md`.

## Impact

- **Code**: `CameraService`, service UVC Windows/Linux, `FaceObservation`, `TfLiteFaceDetector`/classifier baru, `FaceMonitor`, `VerifyScreen`.
- **Assets**: `assets/models/face_mask.tflite` (±8,4 MB, MIT).
- **Dependencies**: `flutter_ffi_uvc` menjadi backend desktop; `camera`/`camera_windows` dapat dihapus setelah migrasi stabil.
- **Platform**: Linux x64 dan Windows x64 dengan kamera USB/UVC.
- **Performa**: dua model per frame (BlazeFace + EfficientNetB0) pada 3 FPS; perlu pengukuran di PC target.
- **Risks**: akurasi masker pada dataset tertentu, FP16 TFLite di Windows/Linux, alignment box dengan preview `BoxFit.cover`/mirror, dan regresi backend Windows.
