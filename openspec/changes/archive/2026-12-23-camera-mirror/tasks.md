# Tasks

## 1. Config dan dokumentasi

- [x] 1.1 Tambahkan field `camera_mirror` (default `false`) di `AppConfig`, `config/kiosk_config.example.json`, dan `docs/config.md`; verifikasi test parsing nilai default/true.
- [x] 1.2 Tambahkan switch **Mirror camera preview** di halaman config dan pastikan tersimpan di patch; verifikasi widget test toggle menyimpan `camera_mirror: true`.

## 2. Runtime kamera

- [x] 2.1 Terapkan `flipHorizontal` dari `camera_mirror` ke `previewTransform` di `UvcCameraService` saat inisialisasi; verifikasi lewat review kode dan test helper transform.
- [x] 2.2 Pastikan `capture()` memakai transform tanpa `flipHorizontal` (rotasi/vertikal tetap); verifikasi unit test `unmirroredCaptureTransform` mempertahankan rotation/flipVertical dan mematikan flipHorizontal.
- [x] 2.3 Jalankan `fvm flutter analyze` dan seluruh `fvm flutter test --no-pub` hijau.
