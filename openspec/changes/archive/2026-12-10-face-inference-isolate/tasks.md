# Tasks

## 1. Worker isolate runner

- [x] 1.1 Buat `IsolateFaceDetectorRunner` (spawn, init modelAsset, antrean FIFO, timeout, fallback langsung) dan verifikasi unit test model asli hijau
- [x] 1.2 Pindah preprocess+decode ke worker (kirim TransferableTypedData, balas box+keypoints) dan verifikasi hasil identik dengan runner langsung
- [x] 1.3 Rakit di `bootstrap.dart` untuk non-demo dan verifikasi `fvm flutter test test/features/face` hijau

## 2. Integrasi

- [x] 2.1 Jalankan `fvm flutter analyze` + full test dan verifikasi hijau
- [x] 2.2 Jalankan `openspec validate face-inference-isolate --strict` dan verifikasi lolos
- [x] 2.3 Update `docs/audit/runtime-bugs-2026-12-10.md` (P1-3 selesai penuh)
