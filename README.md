# AREA31 Kiosk

Aplikasi kiosk check-in dan check-out pengunjung AREA31 untuk **Windows** dan **Linux**.
Berjalan pada kanvas portrait tetap 768 × 1366, terhubung ke CRM AREA31, memakai
scanner QR serial/HID, verifikasi wajah TFLite, dan carousel media sambutan yang
disinkronkan dari API.

**Versi saat ini:** `2.5.1+10` · [Unduh rilis terbaru](https://github.com/amdkholil/kiosk/releases/latest)

## Tampilan

<table>
  <tr>
    <td align="center"><b>Idle</b><br /><img src="docs/screenshots/01-idle.png" alt="Layar idle kiosk" width="280" /></td>
    <td align="center"><b>Verify · Check In</b><br /><img src="docs/screenshots/02-verify-check-in.png" alt="Layar verifikasi check-in" width="280" /></td>
  </tr>
  <tr>
    <td align="center"><b>Verify · Check Out</b><br /><img src="docs/screenshots/03-verify-check-out.png" alt="Layar verifikasi check-out" width="280" /></td>
    <td align="center"><b>Modal sukses</b><br /><img src="docs/screenshots/04-modal-success.png" alt="Modal check-in berhasil" width="280" /></td>
  </tr>
</table>

Screenshot di atas merupakan hasil render widget asli dari golden test, bukan mockup desain.

## Fitur utama

- **Scan pass:** scanner QR serial (`COMx` di Windows) atau input kode manual/HID.
- **Check In:** satu foto JPEG otomatis ±350 ms setelah tombol ditekan, konversi
  grayscale, deteksi wajah BlazeFace, lalu gate visibilitas wajah.
- **Check Out:** langsung mengirim status `out` ke CRM tanpa foto, deteksi wajah,
  gate masker, retry, atau override.
- **Live face overlay:** bounding box dan badge `NO FACE` / `FACE DETECTED` saat
  preview, aktif hanya untuk Check In.
- **Carousel idle:** media dari `GET /api/kiosk/carousel` disimpan ke cache SQLite
  dan file lokal; sinkron saat startup dan tiap awal jam. Kartu hero bisa digeser
  horizontal untuk slide berikutnya/sebelumnya.
- **Halaman konfigurasi:** dibuka dengan menap jam 10 kali (jeda maks. 400 ms).
  Halaman penuh, bukan modal; scanner dan carousel dijeda saat halaman ini terbuka.
  Simpan memakai backup + atomic write, lalu tombol **Restart Now** tersedia.
- **Title bar opsional:** `title_bar_visible` (default `false`). Title bar OS hanya
  tampil bila `fullscreen=false` dan field ini `true`.
- **Peringatan CRM:** penanganan khusus untuk HTTP 400 dan 409
  (`active_restricted_area`), dengan modal error/denied yang sesuai.

## Menjalankan

Dibutuhkan Flutter **3.32.8** (disarankan memakai FVM).

```bash
fvm flutter pub get
cp config/kiosk_config.example.json config/kiosk_config.json
# edit config/kiosk_config.json sesuai perangkat
fvm flutter run -d windows   # atau: -d linux
```

Jalankan verifikasi dengan:

```bash
fvm flutter analyze
fvm flutter test
```

## Konfigurasi

Urutan pencarian config: `KIOSK_CONFIG` → user config → working directory → folder executable.

- Windows: `%LOCALAPPDATA%\AREA31 Kiosk\kiosk_config.json`
- Linux: `<application support>/AREA31 Kiosk/kiosk_config.json`

File di folder instalasi hanya dipakai sebagai seed awal; hasil edit dari halaman
config tidak pernah ditulis ke `Program Files`. Detail field, default, dan contoh
ada di [`docs/config.md`](docs/config.md).

## Build dan rilis

Build Windows otomatis lewat GitHub Actions `.github/workflows/windows-build.yml`
pada push yang menyentuh kode. Workflow menjalankan analyze, test, config helper,
build release, smoke test installer, lalu mempublikasikan installer dan zip portable
sebagai artifact GitHub Release. Detail ada di [`docs/ci-windows.md`](docs/ci-windows.md)
dan [`docs/installer.md`](docs/installer.md).

## Dokumentasi

| Topik | Dokumen |
|---|---|
| Arsitektur & alur state | [`docs/architecture.md`](docs/architecture.md) |
| Konfigurasi & halaman config | [`docs/config.md`](docs/config.md) |
| Log aplikasi & retensi | [`docs/logging.md`](docs/logging.md) |
| Carousel & sinkronisasi media | [`docs/carousel.md`](docs/carousel.md) |
| Gate visibilitas wajah | [`docs/face-gate.md`](docs/face-gate.md) |
| Live face overlay | [`docs/live-face-overlay.md`](docs/live-face-overlay.md) |
| Desain UI & token | [`docs/ui-design.md`](docs/ui-design.md) |
| Demo Linux | [`docs/linux-demo.md`](docs/linux-demo.md) |
| CI Windows | [`docs/ci-windows.md`](docs/ci-windows.md) |
| Installer Windows | [`docs/installer.md`](docs/installer.md) |

Struktur kode mengikuti feature-first: `lib/core/` (config, logging, clock, UI token)
dan `lib/features/` (kiosk, media, camera, face). Spesifikasi perilaku ada di
`openspec/specs/`.
