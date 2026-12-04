# Proposal

## Why

Di perangkat fullscreen (mis. tablet 1200x1920), kanvas 768x1366 tampil di tengah dengan margin besar. `FittedBox` di `KioskCanvas` hanya mengecilkan kanvas, tidak pernah memperbesarnya saat layar lebih besar.

## What Changes

- Bungkus `FittedBox` dengan `SizedBox.expand` agar mendapat tight constraints dan menskalakan kanvas ke atas maupun ke bawah.
- Tambah widget test pada viewport 1200x1920 dan 384x683.
- Golden yang ada tidak berubah karena ukuran 768/384 tetap sama.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

Tidak ada. Ini bug fix implementasi; perilaku “kanvas diskalakan contain ke layar fisik” sudah tercakup requirement `kiosk-runtime`.

## Impact

- `lib/core/ui/canvas/kiosk_canvas.dart`
- `test/core/ui/` (test viewport baru)
