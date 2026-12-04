# Tasks

## 1. Implementasi

- [x] 1.1 Bungkus `FittedBox` di `KioskCanvas` dengan `SizedBox.expand`; verifikasi `flutter analyze` bersih

## 2. Test

- [x] 2.1 Widget test viewport 1200x1920: ukuran render logo header > 294 px dan kanvas mengisi tinggi layar; verifikasi test lulus
- [x] 2.2 Widget test viewport 384x683: kanvas tetap mengecil tanpa overflow; verifikasi test lulus

## 3. Verifikasi

- [x] 3.1 Jalankan `flutter test test/core/ui test/features/kiosk/presentation` dan `flutter analyze`; verifikasi lulus
- [x] 3.2 Jalankan `openspec validate kiosk-canvas-upscale --strict`; verifikasi change valid

## Workflow follow-up

- Commit, push, dan build hanya setelah diminta.
