# Tasks

## 1. Lifecycle preview kamera (Opsi B)

- [x] 1.1 Tambah `isPreviewing`, `activatePreview()`, `deactivatePreview()` pada `CameraService` dan implementasi `UvcCameraService` (init berhenti setelah memilih mode; startPreview mode tersimpan; serialisasi operasi + generation; fallback startPreviewAuto; re-attach texture bila perlu); verifikasi lewat unit test helper/state bila memungkinkan dan review kode.
- [x] 1.2 Orkestrasi di `KioskServices`: langganan `cubit.stream` mengaktifkan stream pada `checkinReady`/`capturing`/`validating` dan menonaktifkan pada fase lain; batalkan subscription saat dispose; verifikasi dengan test shell/cubit atau review + test manual.
- [x] 1.3 Guard capture: `KioskShell` meneruskan status preview aktif, aksi Check In nonaktif sampai kamera siap; perbaiki `retryCamera` agar bisa mengaktifkan ulang preview tanpa buka ulang USB; verifikasi widget test.

## 2. Kartu Kamera & modal preview di ConfigPage

- [x] 2.1 Pisahkan field/switch kamera ke kartu **Kamera** tersendiri (termasuk tombol Preview Kamera dan catatan restart), hapus field kamera dari Basic, pertahankan jarak 24px; verifikasi widget test (4 kartu, field tidak ada di Basic, simpan tetap berisi nilai kamera).
- [x] 2.2 Teruskan `CameraService` dan retry callback dari `KioskShell` ke `ConfigPage`; tambah tombol **Preview Kamera** dan modal preview 4:3 dengan status siap/error, tombol Coba lagi, dan Tutup; aktifkan/deaktifkan stream saat buka/tutup dan bungkus modal dengan tema aktif; verifikasi widget test dengan fake kamera.
- [x] 2.3 Jalankan `fvm flutter analyze` dan seluruh `fvm flutter test --no-pub` hijau.
- [ ] 2.4 Catatan verifikasi manual hardware Windows/Linux: buka modal preview → stream ON, tutup → stream OFF (device tetap terbuka), masuk check-in → preview jalan, kembali idle/checkout → stream OFF, buka-tutup berulang stabil.
