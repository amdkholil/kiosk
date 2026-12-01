# CI Windows (GitHub Actions)

Workflow: `.github/workflows/windows-build.yml` (di root repo ini).

Status terakhir: [run 46577565633](https://github.com/amdkholil/kiosk/actions/runs/46577565633)
sukses. Artifact: `kiosk-windows-setup` ±35,2 MB dan `kiosk-windows-portable` ±44,7 MB.

## Yang dilakukan

- Runner `windows-2022` (Visual Studio 2022 + Windows SDK). `windows-latest`
  sudah membawa VS 2026, sedangkan Flutter 3.32 baru mengenal generator VS
  2019/2022.
- Flutter **3.32.8** via `subosito/flutter-action` (sesuai `.fvmrc`).
- Menguji helper config (`installer/config-tool.ps1`) untuk mode read/write,
  config hilang, JSON rusak, dan field kosong.
- `flutter pub get`, `flutter analyze`, `flutter build windows --release`.
- Memverifikasi `blobs/libtensorflowlite_c-win.dll` ikut terpasang di bundle.
- Menyalin runtime Visual C++ (`msvcp140.dll`, `vcruntime140.dll`,
  `vcruntime140_1.dll`, dll.) ke folder release agar portable dan installer
  berjalan tanpa VC++ Redistributable terpisah.
- Menyiapkan `config/kiosk_config.example.json` di folder release dan memastikan
  config nyata tidak ikut.
- Mengambil versi dari `pubspec.yaml`, lalu mengompilasi installer dengan
  **Inno Setup 6** (`ISCC.exe`).
- Smoke test installer di runner Windows: install, upgrade dengan config lama,
  cek `manual_entry_visible` ikut tersimpan, cek shortcut/startup/Add-Remove
  Programs, lalu uninstall. Smoke test memakai `/VERYSILENT` dengan config yang
  disiapkan khusus; ini bukan jalur deployment yang didukung (deployment normal
  memakai wizard).
- Membuat `kiosk-windows-portable.zip`.
- Memverifikasi setup, zip, isi config, dan ukuran artifact.
- Upload artifact setup dan portable secara terpisah.

## Artifact

| Artifact | Isi |
|---|---|
| `kiosk-windows-setup` | `AREA31-Kiosk-Setup-<versi>.exe` |
| `kiosk-windows-portable` | `kiosk-windows-portable.zip` |

Versi diambil dari `pubspec.yaml` (`version: 1.0.0+1` → setup `1.0.0`, build `1`).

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

Untuk instalasi normal:

1. Unduh artifact `kiosk-windows-setup`.
2. Jalankan `AREA31-Kiosk-Setup-<versi>.exe` sebagai administrator.
3. Isi wizard konfigurasi.
4. Lihat `docs/installer.md` untuk detail upgrade, uninstall, dan rollback.

Untuk portable:

1. Unduh artifact `kiosk-windows-portable`.
2. Ekstrak `kiosk-windows-portable.zip`.
3. Salin `config/kiosk_config.example.json` menjadi `config/kiosk_config.json`.
4. Edit nilainya, lalu jalankan `rebuild_flutter.exe`.

## Catatan

- **Golden test tidak dijalankan di Windows** karena rendering font berbeda;
  jalankan golden di Linux.
- CI hanya **build**, bukan uji kamera/scanner/TFLite di perangkat.
- Installer belum ditandatangani; Windows SmartScreen dapat memperingatkan.
- Wizard memakai bahasa Indonesia (`installer/Indonesian.isl`).
- Artifact publik tidak memuat kredensial; config nyata ditulis saat instalasi.
