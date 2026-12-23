# Proposal

## Why

Kamera kiosk kadang perlu tampilan preview cermin (mirror) agar nyaman dilihat
pengunjung, tetapi foto yang dikirim ke CRM harus tetap orientasi asli dan
overlay wajah harus tetap sejajar dengan preview. Saat ini mirroring tidak
dapat diatur lewat konfigurasi.

## What Changes

- Menambahkan field config `camera_mirror` (boolean, default `false`) dan
  switch **Mirror camera preview** di halaman konfigurasi bagian Basic.
- Saat startup, `UvcCameraService` menerapkan `flipHorizontal` pada
  `previewTransform` kamera sesuai `camera_mirror`.
- Preview kamera dan frame analisis live (`latestFrame`) memakai transform
  yang sama sehingga bounding box/label landmark tetap sejajar.
- Capturing foto tetap **tidak** di-mirror: `capture()` memakai transform
  preview dengan `flipHorizontal: false` sambil mempertahankan rotasi/vertikal.
- Menambahkan dokumentasi (`docs/config.md`, contoh JSON) serta test untuk
  parsing config, penyimpanan switch, dan transform capture unmirrored.

## Capabilities

### New Capabilities

- (tidak ada)

### Modified Capabilities

- `kiosk-configuration`: field opsional baru `camera_mirror` dengan default
  `false`.
- `kiosk-config-editor`: switch untuk mengatur mirroring preview kamera di
  halaman konfigurasi.
- `kiosk-runtime`: perilaku mirroring preview/overlay saat inisialisasi kamera
  dan jaminan foto capture tetap tidak mirror.

## Impact

- `lib/core/config/app_config.dart`, `config/kiosk_config.example.json`,
  `docs/config.md`.
- `lib/features/kiosk/presentation/config/config_page.dart`.
- `lib/features/camera/data/uvc_camera_service.dart`.
- Test config, config page, dan helper transform kamera.
