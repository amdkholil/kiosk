# Tasks

## 1. Protokol mask di worker

- [x] 1.1 Tambah init model mask + pesan JPEG di worker (decode sekali, BlazeFace lalu mask berurutan) dan verifikasi unit test hijau
- [x] 1.2 Petakan label/confidence ke `LowerFaceClassification` di main via kode yang ada dan verifikasi kasus masker on/off/incorrect/noMask/unknown hijau
- [x] 1.3 Sederhanakan `CaptureFlow` (teruskan JPEG, hapus decode main) dan verifikasi `fvm flutter test test/features/face test/features/kiosk` hijau

## 2. Integrasi

- [x] 2.1 Perpanjang test kesetaraan worker-vs-langsung dengan citra masker dan verifikasi identik
- [x] 2.2 Jalankan `fvm flutter analyze` + full test dan verifikasi hijau
- [x] 2.3 Jalankan `openspec validate mask-in-worker --strict` dan verifikasi lolos
