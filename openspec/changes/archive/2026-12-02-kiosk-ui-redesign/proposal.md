# Proposal

## Why

Tampilan kiosk saat ini mengikuti paritas Qt 768×1366 dengan tema gelap-kuning dan layout koordinat tetap. Desain baru (dark amber) sudah disiapkan di `design/area31-kiosk-ui.figcraft` dan membutuhkan struktur UI yang berbeda: kartu video, petunjuk lokasi scanner fisik, modal overlay, serta sumber video yang dapat diatur operator. Selain itu `welcome_video_path` sudah ada di konfigurasi tetapi tidak pernah dipakai karena media player masih hardcode satu aset.

## What Changes

- **BREAKING**: Ganti total tampilan idle, verifikasi, dan layar hasil dengan desain dark amber 768×1366 (header logo, kartu video + slider, kartu scan QR, langkah alur, pill lokasi scanner, kartu detail pengunjung, CTA amber).
- Ubah loading, sukses, denied, dan error dari layar penuh menjadi **modal overlay** di atas layar idle/verifikasi, dengan scrim dan ukuran kartu tetap.
- Tambah konfigurasi `welcome_media` berupa array slide video: `source` (asset, `file://`, `http(s)://`), `poster`, `title`, `subtitle`, dan `duration_ms`, dengan fallback ke `welcome_video_path` lama.
- Tambah pemutar media yang mendukung playlist multi-video, transisi antar slide, jeda di luar fase idle, dan fallback poster/statis saat media gagal.
- **BREAKING (internal)**: restrukturisasi `lib/` menjadi feature-first (`features/kiosk`, `features/face`, `features/camera`, `features/media` + `core` bersama) dengan composition root terpisah, tanpa mengubah perilaku domain.
- **BREAKING (internal)**: ganti state management UI dari `ChangeNotifier` ke Cubit (`KioskCubit`, `MediaCubit`) dengan state immutable, `BlocObserver` untuk trace transisi, dan `BlocListener` untuk side effect (audio, auto-capture, auto-return).
- **BREAKING**: Hapus acuan paritas Qt pada dokumentasi (`docs/ui-parity.md`) dan ganti dengan dokumen desain baru.
- Perbarui golden/parity test dan widget test agar mengikuti layout baru.

## Capabilities

### New Capabilities
- `kiosk-ui`: perilaku tampilan kiosk — susunan layar idle dan verifikasi, petunjuk lokasi scanner fisik, modal overlay untuk loading/sukses/denied/error, serta aturan visual yang dapat diuji (kontras, ukuran target sentuh, jumlah dot slider).

### Modified Capabilities
- `kiosk-configuration`: menambah konfigurasi `welcome_media` (array multi-sumber, validasi, fallback ke `welcome_video_path`).
- `kiosk-runtime`: mengganti requirement layar idle, layar verifikasi, layar hasil, dan media sambutan agar sesuai desain baru dan pemutaran playlist dari konfigurasi.

## Impact

- **UI**: `lib/ui/screens/*`, `lib/ui/widgets/*`, `lib/ui/design/kiosk_canvas.dart`, `lib/ui/app_theme.dart`, `lib/ui/kiosk_shell.dart`.
- **Struktur**: seluruh `lib/domain`, `lib/data`, `lib/platform`, dan `lib/ui` dipindahkan ke `lib/features/<feature>/{domain,data,presentation}` dan `lib/core`; `lib/app.dart` dipecah menjadi `bootstrap.dart` (composition root) + `app.dart`.
- **Media**: `lib/platform/media/kiosk_media.dart` (playlist + normalisasi URI), `lib/app.dart` (inisialisasi dari config).
- **Config**: `lib/core/config/app_config.dart`, `config/kiosk_config.json`, `config/kiosk_config.example.json`, `config/kiosk_config.linux.json`.
- **Aset**: `assets/logo_header.png` perlu didaftarkan di `pubspec.yaml`; `assets/video/intro.mp4` dan `assets/images/intro_poster.jpg` tetap dipakai sebagai slide pertama.
- **Test**: `test/core/config/app_config_test.dart`, `test/ui/ui_parity_test.dart`, `test/ui/golden_parity_test.dart`, `test/ui/kiosk_shell_test.dart`, golden images.
- **Dependency**: `bloc` + `flutter_bloc` (runtime), `bloc_test` (dev), menggantikan peran `ChangeNotifier` untuk state UI.
- **Docs/spec**: `docs/ui-parity.md` diganti; delta spec `kiosk-runtime` dan `kiosk-configuration`; capability baru `kiosk-ui`.
- Tidak ada perubahan pada kontrak CRM, face gate, QR input, atau installer.
