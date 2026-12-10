# Tasks

## 1. Auto-return verify 60s (privasi)

- [x] 1.1 Tambah `_verifyTimer` di `KioskCubit` (start saat checkinReady/checkoutReady, cancel saat aksi/scan/reset) dan verifikasi test timer baru hijau
- [x] 1.2 Verifikasi `fvm flutter test test/features/kiosk` hijau

## 2. Pause live monitor saat capturing

- [x] 2.1 Tambah `pause()` di `FaceMonitor` (tanpa reset state) + panggil dari shell saat capturing, verifikasi test monitor hijau
- [x] 2.2 Verifikasi `fvm flutter test test/features/face` hijau

## 3. Durasi konsisten + log aman + config jujur

- [x] 3.1 Pakai `item.duration` untuk image di `MediaCubit` + bawa durasi dari config di `CarouselRecord`, verifikasi media tests hijau
- [x] 3.2 Ganti log CRM tanpa body (redacted) + warning deprecated ntfy di config, verifikasi analyze bersih
- [x] 3.3 Tambah `lastError`/warning resume serial + dokumentasikan batas non-ASCII, verifikasi kiosk tests hijau

## 4. Integrasi

- [x] 4.1 Jalankan `fvm flutter analyze` + full test dan verifikasi hijau
- [x] 4.2 Jalankan `openspec validate audit-runtime-followup --strict` dan verifikasi lolos
