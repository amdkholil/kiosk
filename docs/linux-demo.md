# Demo di Linux

Linux memakai **kamera UVC asli + detektor wajah TFLite** bila kamera
tersedia. Mode demo tetap bisa dipaksa dengan `KIOSK_DEMO=true` untuk menguji
alur UI/CRM tanpa hardware. Windows tetap memakai kamera asli + TFLite.

## Kamera Linux (UVC)

`flutter_ffi_uvc` membuka kamera lewat node USB, sehingga user kiosk perlu
izin baca-tulis. Tampilkan aturan udev untuk kamera yang terdeteksi:

```bash
./tools/setup_uvc_linux.sh
```

Skrip hanya mencetak perintah; jalankan sendiri perintah `sudo` yang
ditampilkan, lalu cabut dan colok ulang kamera.

- `camera_index` memilih kamera berdasarkan urutan enumerasi UVC, bukan
  nomor `/dev/videoN`.
- `camera_width` dan `camera_height` menjadi target pemilihan mode; mode
  MJPEG diprioritaskan, lalu mode terdekat yang berhasil mengalirkan frame.
- `blobs/libtensorflowlite_c-linux.so` ikut dibundel untuk inferensi TFLite.
  Jika library atau model gagal dimuat, capture menampilkan pesan error dan
  tidak mengirim status ke CRM.
- Jika kamera tidak ditemukan atau izin ditolak, preview kosong dan aplikasi
  tetap berjalan.

Untuk memaksa mode demo:

```bash
fvm flutter run -d linux \
  --dart-define=KIOSK_DEMO=true \
  --dart-define=KIOSK_CONFIG=config/kiosk_config.linux.json
```

## 1. Jalankan mock CRM

```bash
cd rebuild_flutter
python3 tools/mock_crm.py --port 8002
```

Kode uji:

| Kode | Status backend | Perilaku |
|---|---|---|
| `V-001` | `200`, `waiting` | boleh Check In |
| `V-002` | `200`, `in` | boleh Check Out |
| `V-003` | `400`, `Your status is out` | akses ditolak: kunjungan sudah ditutup |
| `V-004` | `400`, `Not Validation Level One` | akses ditolak: validasi level satu belum selesai |
| `V-005` | `400`, `Not Validation` | akses ditolak: belum divalidasi |
| `V-006` | `200`, `in`, restricted area aktif | checkout ditolak `409 active_restricted_area` |
| kode lain | `400`, `ERROR` | error: kode visitor tidak ditemukan |

Untuk menguji `Not Authentication`, jalankan mock dengan kredensial yang
diwajibkan lalu isi kredensial aplikasi dengan nilai yang salah:

```bash
python3 tools/mock_crm.py --port 8002 --username kiosk --password secret
```

Jika `--username` tidak diisi, mock menerima semua kredensial.

## 2. Jalankan aplikasi

```bash
cd rebuild_flutter
fvm use 3.32.8
fvm flutter run -d linux \
  --dart-define=KIOSK_CONFIG=config/kiosk_config.linux.json
```

Tanpa `KIOSK_DEMO`, aplikasi memakai kamera UVC dan TFLite Linux. Jika kamera
belum siap atau izin belum diberikan, gunakan mode demo di atas untuk menguji
alur UI/CRM.

## 3. Alur uji

1. Ketik `V-001` langsung di keyboard (scanner HID), lalu tekan **Enter**.
   Tidak ada form input yang terlihat; input ditangkap secara tersembunyi.
2. Data pengunjung muncul -> tekan **Check In**.
3. Foto diambil **otomatis** setelah ~350 ms; tidak ada tombol Take Photo.
4. Detektor TFLite memvalidasi wajah; pada `KIOSK_DEMO=true`, detektor demo
   selalu mengembalikan wajah valid -> status `in` dikirim ke mock CRM.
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

- Kamera demo menghasilkan JPEG sintetis (tidak memakai webcam) dan hanya
  dipakai saat `KIOSK_DEMO=true`.
- Detektor demo selalu mengembalikan wajah valid; ini hanya untuk menguji alur
  UI/CRM, bukan validasi wajah nyata.
- `V-003` menguji jalur "sudah check-out", `V-004` "validasi level satu belum
  selesai", `V-005` "belum divalidasi", dan `V-006` "checkout diblokir
  restricted area".
- State mock CRM kembali ke awal setiap server dijalankan ulang.
- Fullscreen mengikuti `fullscreen` di config; demo Linux default `false`
  (jendela 768x1366), produksi Windows `true`.
