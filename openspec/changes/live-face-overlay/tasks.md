# Tasks

## 1. Backend UVC Linux + Windows

- [ ] 1.1 Generalisasi service kamera Linux menjadi `UvcCameraService` yang dipakai Linux dan Windows; verifikasi enumerasi, preview, capture, dan dispose di kedua platform.
- [ ] 1.2 Ganti `WindowsCameraService`/`camera_windows` dengan backend UVC, lalu hapus dependency `camera`/`camera_windows` dan kode yang tidak terpakai; verifikasi `flutter analyze`, `flutter build linux`, dan `flutter build windows`.
- [ ] 1.3 Pastikan `camera_index`, `camera_width`, dan `camera_height` tetap berfungsi di Windows dan Linux; verifikasi dengan kamera fisik pada kedua platform.

## 2. Frame source dan box wajah

- [x] 2.1 Tambahkan akses frame terbaru ke `CameraService` dan implementasi UVC (`copyLatestFrame`); verifikasi frame RGBA dapat dibaca tanpa antrean.
- [x] 2.2 Tambahkan `NormalizedBox? box` ke `FaceObservation` dan isi dari `DetectedFace.box`; verifikasi unit test box/landmark.
- [x] 2.3 Pastikan frame live tidak disimpan, tidak dikirim ke CRM, dan tidak masuk log; verifikasi dengan test redaksi/log.

## 3. Model masker lower-face

- [x] 3.1 Tambahkan `assets/models/face_mask.tflite` dari `face_mask_fp16.tflite` (MIT, SHA-256 `4476f50b0c79adfa76f380a4c2b64b0793684522fd65e61c283ddc7d7a9d6af7`) dan daftarkan sebagai asset; verifikasi file termuat.
- [x] 3.2 Implementasikan classifier crop wajah 224x224 RGB dan mapping `Mask On`→0.3 (warning, dapat di-override), `Mask Incorrect`→0.3, `No Mask`→1.0; verifikasi test mapping dan confidence rendah→null.
- [x] 3.3 Integrasikan classifier ke detektor capture sehingga `lowerFaceVisibility` terisi; verifikasi gate capture untuk masker/no mask/masker salah.
- [x] 3.4 Verifikasi library TFLite Linux/Windows memuat model FP16; jika gagal, dokumentasikan dan siapkan model alternatif.

## 4. FaceMonitor 3 FPS

> **Superseded:** pipeline live dua model digantikan oleh `live-face-blazeface-gate`; BlazeFace-only untuk box/status, masker hanya di capture gate.

- [x] 4.1 Implementasikan `FaceMonitor` yang mengambil frame terbaru setiap ~333 ms dan melewati tick jika inferensi masih berjalan; verifikasi test timer/throttle.
- [x] 4.2 Jalankan BlazeFace + mask classifier di monitor dan publish status/box; verifikasi status tidak menumpuk dan frame lama dibuang.
- [x] 4.3 Hentikan monitor saat idle/modal/keluar layar verifikasi; verifikasi test lifecycle.

## 5. Overlay UI

- [x] 5.1 Ganti badge `FACE CHECK` dengan `FACE OK`/`FACE COVERED`/`NO FACE` beserta warna; verifikasi widget test setiap status.
- [x] 5.2 Gambar bounding box dengan `CustomPaint` dan koreksi `BoxFit.cover`/mirror; verifikasi widget/golden test posisi box.
- [x] 5.3 Pastikan overlay tidak memblokir tombol aksi dan tetap informatif; verifikasi test interaksi.

## 6. Verifikasi integrasi

- [x] 6.1 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh suite lulus.
- [x] 6.2 Uji Linux dengan kamera fisik: badge, box, masker, no face, check-in/check-out, dan performa 3 FPS.
- [ ] 6.3 Uji Windows dengan kamera UVC: preview, badge, box, capture, gate, dan installer.
- [x] 6.4 Dokumentasikan sumber/lisensi model, batasan akurasi masker, dan cara mengganti model; verifikasi dokumen sesuai implementasi.

## Workflow follow-up

- Arsipkan change setelah implementasi dan verifikasi Linux/Windows selesai.
- Verifikasi spec `live-face-overlay` dan `face-visibility-gate` hasil arsip.
