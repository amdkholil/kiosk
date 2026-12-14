# Proposal

## Why

Update kiosk hari ini manual: unduh artifact dari GitHub, jalankan installer di tiap unit. Dengan kiosk yang punya akses internet, pemeriksaan dan pengunduhan versi baru bisa dilakukan dari halaman setting oleh operator, menyisakan hanya persetujuan UAC dan wizard instalasi yang memang harus interaktif.

## What Changes

- Section baru "Update Aplikasi" di halaman Config: versi saat ini, tombol Cek Update, status hasil, dan tombol Download & Install saat versi baru tersedia.
- Pemeriksaan versi via GitHub Releases API publik (`releases/latest`); banding semver dengan versi aplikasi (`package_info_plus`).
- Download setup exe versi baru ke `%TEMP%`, verifikasi SHA256 (dipublish CI), jalankan installer, lalu aplikasi exit agar instalasi berjalan.
- CI ikut mempublish file checksum `.sha256` per artifact setup exe.
- Scope awal: Windows. Linux menyusul setelah ada artifact paket di CI.

## Capabilities

### New Capabilities

- `app-updater`: pemeriksaan versi, download, verifikasi checksum, dan peluncuran installer dari dalam aplikasi.

### Modified Capabilities

- `kiosk-config-editor`: halaman config bertambah section Update Aplikasi (versi, status cek, tombol aksi).

## Impact

- Kode baru: `lib/features/updater/` (domain: versi + status; data: GitHub releases client, downloader, launcher).
- Diubah: `ConfigPage` (section baru), CI `windows-build.yml` (publish checksum), docs (`installer.md` + `config.md`).
- Tidak ada perubahan alur tamu, CRM, kamera, maupun media.
