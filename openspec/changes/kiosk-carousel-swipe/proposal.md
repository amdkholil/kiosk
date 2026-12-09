# Proposal

## Why

Carousel idle saat ini hanya berganti otomatis. Pengunjung atau petugas belum bisa memilih slide secara manual tanpa menunggu durasi habis.

## What Changes

- Menambahkan gesture geser horizontal pada kartu hero carousel.
- Geser ke kiri berpindah ke slide berikutnya; geser ke kanan ke slide sebelumnya.
- Swipe hanya diproses bila perpindahan horizontal minimal 80 px dan lebih dominan dari perpindahan vertikal.
- Swipe mereset timer auto-play slide.
- Gesture diabaikan bila hanya ada satu slide.
- `MediaCubit` mendapat method `previous()` dengan wrap-around.
- Tidak memakai `PageView` atau animasi drag-follow; perpindahan slide tetap memakai player video tunggal.
- Tidak mengubah endpoint, cache, atau jadwal sinkronisasi carousel.

## Capabilities

### New Capabilities

- `kiosk-carousel-navigation`: navigasi manual carousel idle lewat gesture geser.

### Modified Capabilities

Tidak ada.

## Impact

- **Code**: `IdleScreen._HeroCard`, `KioskShell`, `MediaCubit`.
- **UI**: gesture pada area hero; dot dan indikator tetap seperti sekarang.
- **Behavior**: video/image tidak restart selain karena pergantian slide yang memang disengaja.
- **Tests**: cubit previous, widget gesture, dan wiring shell.
- **Risks**: gesture bisa bertabrakan dengan kontrol video; `NoVideoControls` harus tetap dipertahankan.
