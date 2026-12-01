# CI Windows (GitHub Actions)

Workflow: `.github/workflows/windows-build.yml` (di root repo ini).

Status terakhir: [run 46557313732](https://github.com/amdkholil/kiosk/actions/runs/46557313732)
sukses, artifact `kiosk-windows` ±44,5 MB.

## Yang dilakukan

- Runner `windows-2022` (Visual Studio 2022 + Windows SDK). `windows-latest`
  sudah membawa VS 2026, sedangkan Flutter 3.32 baru mengenal generator VS
  2019/2022.
- Flutter **3.32.8** via `subosito/flutter-action` (sesuai `.fvmrc`).
- `flutter pub get`, `flutter analyze`, `flutter build windows --release`.
- Memverifikasi `blobs/libtensorflowlite_c-win.dll` ikut terpasang di bundle.
- Menyertakan `config/kiosk_config.json` (dari `config/kiosk_config.example.json`)
  dan `config/README-config.md` di samping `rebuild_flutter.exe`.
- Upload artifact `kiosk-windows` berisi `build/windows/x64/runner/Release/`.

## TFLite DLL

`tflite_flutter` memuat DLL saat runtime:

```
<folder exe>/blobs/libtensorflowlite_c-win.dll
```

Repo sudah menyertakan DLL Windows x64 (TensorFlow Lite C v2.17.1). Detail
sumber dan checksum ada di `blobs/README.md`. Langkah build CMake menyalinnya
ke bundle, dan workflow akan gagal bila DLL tidak ikut terpasang.

## Native dependencies

| Paket | Di Windows |
|---|---|
| `camera_windows` | Dibangun oleh CMake runner Windows |
| `media_kit_libs_video` | DLL video/audio dibundel otomatis |
| `window_manager` | Plugin Windows normal |
| `tflite_flutter` | Memakai DLL di atas |

## Setelah artifact diunduh

1. Ekstrak artifact `kiosk-windows`.
2. Sesuaikan `config/kiosk_config.json` (URL CRM, username/password, scanner,
   kamera, fullscreen). Lihat `config/README-config.md`.
3. Jalankan `rebuild_flutter.exe`.

Aplikasi mencari konfigurasi di working directory, lalu di folder exe, jadi
shortcut dengan "Start in" berbeda tetap menemukan `config/kiosk_config.json`.

## Catatan

- **Golden test tidak dijalankan di Windows** karena rendering font berbeda;
  jalankan golden di Linux.
- CI hanya **build**, bukan uji kamera/scanner/TFLite di perangkat.
- Code signing opsional; tanpa sertifikat, Windows SmartScreen akan memperingatkan.
