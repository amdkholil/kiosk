# Tasks

## 1. Token + palet terang

- [x] 1.1 Tambah `KioskPalette.light` + resolver tema non-const dan verifikasi unit test mapping token hijau
- [x] 1.2 Pindahkan ~30 warna hardcoded ke token dan verifikasi `fvm flutter analyze` bersih + golden dark tidak berubah

## 2. Saklar + config

- [x] 2.1 Tambah tombol saklar 56px di kiri jam (di luar gesture) + notifier tema instan dan verifikasi widget test hijau
- [x] 2.2 Tambah `theme_mode` di `AppConfig` + persist pilihan dan verifikasi config test hijau

## 3. Integrasi

- [x] 3.1 Tambah goldens terang + background window ikut tema dan verifikasi full test hijau
- [x] 3.2 Jalankan `openspec validate light-mode --strict` dan verifikasi lolos
