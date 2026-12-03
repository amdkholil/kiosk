# Tasks

## 1. Dependensi dan pemilihan backend

- [x] 1.1 Tambahkan `flutter_ffi_uvc: ^1.3.0` ke `pubspec.yaml`, jalankan `flutter pub get`, lalu verifikasi dependency ter-resolve untuk Dart 3.8.1/Flutter 3.32.8.
- [x] 1.2 Ubah pemilihan service di `lib/bootstrap.dart` menjadi: `KIOSK_DEMO=true` → demo, Windows → Windows, Linux → Linux, platform lain → demo; pisahkan logika ini ke helper yang dapat diuji dan verifikasi dengan unit test `flutter test`.
- [ ] 1.3 Pastikan `camera_windows` dan jalur Windows tidak dihapus; verifikasi `flutter build windows` atau workflow Windows CI tetap berhasil.

## 2. Linux camera service

- [x] 2.1 Implementasikan `LinuxCameraService` di `lib/features/camera/data/linux_camera_service.dart` yang memakai `flutter_ffi_uvc`: enumerasi perangkat, pilih `camera_index` dengan clamp, buka device, buat texture, jalankan `startPreviewAuto`, dan tampilkan preview `Texture`; verifikasi dengan `flutter analyze` dan preview kamera di Linux.
- [x] 2.2 Implementasikan capture JPEG `takePicture(quality: 90)` dan konversi JPEG ke `GrayImage` untuk gate, dengan penanganan error saat kamera belum siap; verifikasi capture menghasilkan foto dan frame grayscale.
- [x] 2.3 Implementasikan lifecycle `dispose` (stop preview, dispose texture, close device) dan pemetaan error izin/device ke `errorMessage`; verifikasi aplikasi tetap berjalan saat kamera dicabut atau izin ditolak.

## 3. Runtime TFLite Linux

- [x] 3.1 Tambahkan `blobs/libtensorflowlite_c-linux.so` (Linux x86_64, TensorFlow Lite C v2.17.1 dari rilis `tphakala/tflite_c`), catat sumber, lisensi, dan SHA-256 di `blobs/README.md`; verifikasi dengan `file` dan `sha256sum`.
- [x] 3.2 Tambahkan aturan install library TFLite Linux ke `linux/CMakeLists.txt`; verifikasi `build/linux/x64/*/bundle/blobs/libtensorflowlite_c-linux.so` ada setelah build.
- [x] 3.3 Verifikasi `TfliteFaceDetector` memuat model `assets/models/face_detection_short_range.tflite` dan menghasilkan `FaceObservation` pada capture kamera Linux; verifikasi dengan capture wajah nyata atau fixture yang setara.

## 4. Izin dan dokumentasi

- [x] 4.1 Tambahkan skrip/dokumentasi aturan udev untuk vendor/product ID kamera UVC yang terdeteksi; skrip hanya menampilkan perintah, tidak menjalankan `sudo` otomatis; verifikasi perintah dapat dijalankan operator.
- [x] 4.2 Perbarui `docs/linux-demo.md` dan `docs/config.md` untuk menjelaskan `camera_index` sebagai urutan perangkat UVC, `camera_width`/`camera_height` sebagai target mode, izin udev, dan `KIOSK_DEMO=true`; verifikasi isi dokumen sesuai hasil uji.

## 5. Verifikasi integrasi

- [x] 5.1 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh test lulus.
- [x] 5.2 Uji end-to-end di Linux dengan kamera fisik: preview, scan `V-001`, Check In, capture, gate TFLite, kirim status ke mock CRM, dan layar sukses; tentukan `camera_index` default yang benar.
- [ ] 5.3 Verifikasi build Windows tetap berhasil dan backend `camera_windows` tidak berubah; jalankan workflow Windows CI atau `flutter build windows`.

## Workflow follow-up

- Arsipkan change setelah implementasi dan verifikasi Linux/Windows selesai.
- Verifikasi spec `kiosk-runtime` hasil arsip memuat requirement kamera Linux dan TFLite Linux.
