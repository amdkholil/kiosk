# Design

## Context

Lihat `proposal.md` untuk motivasi. Saat ini `UvcCameraService` memakai
`flutter_ffi_uvc`: `previewTransform` plugin dibiarkan default (identity),
preview ditampilkan lewat `Texture`, `latestFrame()` memanggil
`copyLatestFrameTransformed(_camera.previewTransform)`, dan `takePicture()`
default memakai `previewTransform` yang sama. Belum ada field config untuk
mirroring.

## Goals / Non-Goals

**Goals:**
- Switch `camera_mirror` mengatur mirror horizontal pada preview dan frame
  analisis live sekaligus menjaga overlay wajah sejajar.
- Foto capture ke CRM tetap tidak mirror (rotasi/vertikal tetap).
- Default `false` menjaga perilaku produksi sekarang.

**Non-Goals:**
- Tidak menambah setting rotasi atau flip vertikal.
- Tidak mengubah perilaku kamera demo (placeholder statis).
- Tidak mengubah gate capture/validasi wajah.

## Decisions

- **Config**: field boolean `camera_mirror` default `false` di `AppConfig`
  (`_readBool`), switch **Mirror camera preview** di `_basicSwitches` halaman
  config, contoh JSON + `docs/config.md`.
- **Penerapan transform**: di `UvcCameraService.initialize()` setelah
  `startPreview` + `attachPreviewTexture` dan sebelum `_ready = true`:
  `_camera.setPreviewTransform(_camera.previewTransform.copyWith(flipHorizontal: config.cameraMirror))`.
  Transform dipertahankan untuk `rotation`/`flipVertical`; hanya horizontal
  yang diatur setting. Karena plugin memakai transform yang sama untuk
  rendering preview native dan `copyLatestFrameTransformed`, preview, kotak
  wajah, dan landmark tetap sinkron tanpa perubahan di `VerifyScreen`.
- **Capture**: `takePicture(quality: 90, transform: _camera.previewTransform.copyWith(flipHorizontal: false))`.
  Helper murni `unmirroredCaptureTransform(UvcPreviewTransform)` dipisah agar
  bisa diuji tanpa perangkat. `capture()` tetap memakai transform capture ini
  meski `previewTransform` sedang mirror.
- **Getter `previewMirrored`**: sudah membaca `previewTransform.flipHorizontal`
  sehingga otomatis mengikuti setting setelah transform diterapkan.
- Diterapkan saat startup; perubahan setting berlaku setelah Simpan Config +
  Restart seperti setting kamera lain.

## Risks / Trade-offs

- [Transform diterapkan setelah preview mulai] → bisa ada satu frame awal
  belum mirror sebelum `_ready = true`; diterapkan sebelum UI menganggap kamera
  siap sehingga dampaknya minimal.
- [Plugin mengabaikan transform untuk Texture di sebagian backend] → test
  end-to-end perangkat tetap diperlukan; helper transform dan perilaku capture
  diuji unit.
- [Foto capture terlihat beda arah dari preview] → memang disengaja: preview
  selfie mirror, foto CRM orientasi asli.
