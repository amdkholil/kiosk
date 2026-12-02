# Demo di Linux

Linux memakai **kamera dan detektor wajah demo** agar alur bisa dicoba tanpa
webcam/TFLite native. Windows tetap memakai kamera asli + TFLite.

## 1. Jalankan mock CRM

```bash
cd rebuild_flutter
python3 tools/mock_crm.py --port 8002
```

Kode uji:

| Kode | Status | Perilaku |
|---|---|---|
| `V-001` | `waiting` | boleh Check In |
| `V-002` | `in` | boleh Check Out |
| `V-003` | `out` | akses ditolak |
| `V-004` | `waiting`, belum validasi | akses ditolak |

## 2. Jalankan aplikasi

```bash
cd rebuild_flutter
fvm use 3.32.8
fvm flutter run -d linux \
  --dart-define=KIOSK_CONFIG=config/kiosk_config.linux.json
```

Jika ingin memaksa mode demo di platform lain:

```bash
fvm flutter run -d linux \
  --dart-define=KIOSK_DEMO=true \
  --dart-define=KIOSK_CONFIG=config/kiosk_config.linux.json
```

## 3. Alur uji

1. Ketik `V-001` langsung di keyboard (scanner HID), lalu tekan **Enter**.
   Tidak ada form input yang terlihat; input ditangkap secara tersembunyi.
2. Data pengunjung muncul -> tekan **Check In**.
3. Foto diambil **otomatis** setelah ~350 ms; tidak ada tombol Take Photo.
4. Detektor demo mengembalikan wajah valid -> status `in` dikirim ke mock CRM.
5. Cek terminal mock CRM untuk log `PUT`.
6. Untuk check-out, ketik `V-002` lalu Enter -> **Check Out**.

## Media (video + audio)

Video sambutan dan audio prompt memakai `media_kit` (libmpv).

- Build dengan skrip:
  ```bash
  ./tools/build_linux.sh
  ```
- Jalankan demo (mock CRM + aplikasi):
  ```bash
  ./tools/run_linux_demo.sh
  ```
- `tools/setup_mpv_linux.sh` mengunduh `libmpv-dev` dan menyiapkan `mpv.pc`
  lokal di `.mpv-dev/` (tanpa sudo).
- Runtime membutuhkan `libmpv.so.2`; jika belum ada:
  ```bash
  sudo apt install libmpv2
  ```
- Di Windows, `media_kit_libs_video` membawa DLL yang diperlukan.

## Icon aplikasi

Di Linux, kiosk memakai `assets/icon.png` sebagai icon window dan taskbar.
Asset tersebut ikut dibundel ke `data/flutter_assets/assets/icon.png`, lalu
dimuat setelah window siap. Jika icon gagal dimuat, aplikasi tetap berjalan.

Batasan:

- Integrasi menu launcher Linux (`.desktop`, icon hicolor, `StartupWMClass`)
  belum disertakan. Di GNOME/Wayland, dock atau menu aplikasi dapat tetap
  memakai icon generik.
- Windows tetap memakai `windows/runner/resources/app_icon.ico`; jalur icon
  Linux dibatasi dengan `Platform.isLinux`.

## Catatan

- Kamera demo menghasilkan JPEG sintetis (tidak memakai webcam).
- Detektor demo selalu mengembalikan wajah valid; ini hanya untuk menguji alur UI/CRM.
- `V-004` menguji jalur "akses ditolak".
- State mock CRM kembali ke awal setiap server dijalankan ulang.
- Fullscreen mengikuti `fullscreen` di config; demo Linux default `false`
  (jendela 768x1366), produksi Windows `true`.
