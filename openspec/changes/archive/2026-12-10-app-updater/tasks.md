# Tasks

## 1. Pemeriksa + pengunduh update

- [x] 1.1 Buat domain versi semver + status update dan verifikasi unit test hijau
- [x] 1.2 Buat `GithubReleasesClient` (latest + asset setup exe + sha256) dan verifikasi test dengan fake transport hijau
- [x] 1.3 Buat download ke %TEMP% + verifikasi SHA256 streaming dan verifikasi test file cocok/tidak cocok hijau

## 2. UI setting + peluncur

- [x] 2.1 Tambah section Update Aplikasi di `ConfigPage` (versi, status, tombol) dan verifikasi widget test hijau
- [x] 2.2 Tambah peluncuran installer + exit (pola `_restartApp`) dan verifikasi manual di Windows
- [x] 2.3 Tambah publish `.sha256` di CI + docs dan verifikasi artifact rilis memuat checksum

## 3. Integrasi

- [x] 3.1 Jalankan `fvm flutter analyze` + full test dan verifikasi hijau
- [x] 3.2 Jalankan `openspec validate app-updater --strict` dan verifikasi lolos
