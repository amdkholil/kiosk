# UI Parity dengan Qt (768x1366)

Target: paritas visual dengan aplikasi PyQt pada kanvas **768x1366 portrait**.
Kanvas logis diskalakan dengan `FittedBox` (`BoxFit.contain`) ke layar fisik.

## Pemetaan elemen

| Elemen Qt | Posisi/ukuran | Flutter |
|---|---|---|
| `label_logo1` | (10,5) 760x191 | `Image.asset(logo_welcome4.png)` |
| `widget_video` | (10,190) 731x511 | video loop `media_kit` di (20,230) 707x401 (poster untuk golden test) |
| `label_logo_centre` | (20,390) 731x831 | teks kuning Arial 40 |
| `label_qrcode` | (200,850) 301x401 | `Image.asset(qrcode.png)` |
| `label_qrcode_guide` | (540,900) 131x131 | `Image.asset(guide.png)` |
| `widget_frame` verify | (10,180) 741x1171 | `VerifyScreen` |
| `lb_info` camera | (30,190) 691x371 | `KioskCameraPreview` |
| `vl_info` | (20,590) 711x391 | name/company/status `#B8BE33` |
| `lb_description_4` | (30,1000) 691x91 | deskripsi kunjungan |
| `checkin_bt` | (260,1110) 231x71 | tombol `#00BFFF` radius 35 |
| checkout button | (230,1110) 290x71 | tombol merah radius 35 |
| `lb_info_2` denied | (30,350) 691x371 | teks blink 500 ms |
| denied icon | (180,850) 401x401 | `Image.asset(denied_icon.png)` |
| error message | (20,390) 731x831 | teks merah 45 |
| no_wifi | (200,850) 301x401 | `Image.asset(no_wifi.png)` |
| `lb_close` | (10,1250) 71x91 | area klik transparan |

## Delta yang disengaja

| Delta | Alasan |
|---|---|
| Video/audio asli memakai `media_kit` (libmpv); golden test memakai poster agar deterministik | Video tidak dapat dirender stabil di golden test; build Linux memakai `tools/setup_mpv_linux.sh` |
| Input kode memakai **TextField 1x1 offscreen** (opacity 0) saat idle | Tidak ada form terlihat, seperti Qt; scanner HID/manual tetap bisa masuk |
| **Auto-capture** saat Check In (~350 ms), tanpa tombol Take Photo | Qt langsung memanggil `capture_screenshot()` saat Check In |
| `success.gif` dihapus dari layar sukses | Qt menyimpan aset ini tetapi tidak memakainya |
| Close area transparan | Mengikuti Qt (label close tanpa teks), tetap dapat diklik |
| Font **Liberation Sans** dibundel (metrik mirip Arial) | Arial tidak tersedia lintas platform; Liberation Sans memberi paritas metrik dan render konsisten |
| Validasi ditampilkan sebagai **overlay** di frame verify | Qt tidak punya layar validasi; overlay menjaga tampilan tetap di frame yang sama |

## Verifikasi

- Widget test posisi: `test/ui/ui_parity_test.dart`.
- Golden test: `test/ui/golden_parity_test.dart` (home, verify, denied, error, kanvas 768/384).
- Test aset: semua aset gambar/video/audio termuat.
- Test input tersembunyi dan auto-capture: `test/ui/kiosk_shell_test.dart`.
- CI Windows: `.github/workflows/windows-build.yml` (lihat `docs/ci-windows.md`).
