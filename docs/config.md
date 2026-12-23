# Konfigurasi Kiosk

Kiosk memuat konfigurasi JSON saat startup. Lokasi default:

```
config/kiosk_config.json
```

Lokasi lain dapat diberikan lewat `--dart-define`:

```bash
flutter run -d windows --dart-define=KIOSK_CONFIG=config/kiosk_config.json
```

Mulai dari contoh:

```bash
cp config/kiosk_config.example.json config/kiosk_config.json
```

> `config/kiosk_config.json` tidak boleh di-commit karena memuat kredensial perangkat.

## Di instalasi Windows

Installer menulis config ke:

```text
C:\Program Files\AREA31 Kiosk\config\kiosk_config.json
```

Folder `Program Files` hanya bisa diedit dengan hak administrator. Config
disimpan plaintext karena dibaca langsung oleh aplikasi; batasi akses user
kiosk dan jangan membagikan file ini. Saat upgrade, installer mengisi wizard
dengan nilai lama lalu menimpa file ini setelah dikonfirmasi.

## Field

| Field | Wajib | Default | Keterangan |
|---|---|---|---|
| `version` | ya | `1` | Versi skema konfigurasi |
| `crm_base_url` | ya | - | Base URL CRM, harus http/https dan diakhiri `/` (dinormalisasi otomatis) |
| `username` | bersama `password` | - | Kredensial perangkat untuk Basic Auth |
| `password` | bersama `username` | - | Kredensial perangkat untuk Basic Auth |
| `scanner_port` | tidak | - | Port scanner serial, mis. `COM7` atau `/dev/ttyUSB0`; kosongkan untuk scanner HID |
| `scanner_baud_rate` | tidak | `9600` | Baud rate scanner serial (8N1, tanpa flow control) |
| `idle_timeout_ms` | tidak | `7000` | Waktu kembali ke layar idle |
| `camera_index` | tidak | `0` | Indeks kamera; Windows memakai urutan `availableCameras()`, Linux memakai urutan perangkat UVC |
| `camera_width` / `camera_height` | tidak | `640` / `480` | Windows: preset resolusi; Linux: target pemilihan mode kamera |
| `camera_mirror` | tidak | `false` | Mirror horizontal untuk preview kamera + overlay wajah; foto capture ke CRM tetap orientasi asli |
| `fullscreen` | tidak | `true` | Mode fullscreen |
| `title_bar_visible` | tidak | `false` | Tampilkan title bar OS saat tidak fullscreen |
| `welcome_video_path` | tidak | `assets/video/intro.mp4` | Fallback satu video bila `welcome_media` tidak ada/kosong (deprecated) |
| `welcome_media` | tidak | - | Array slide media sambutan, lihat bagian Media sambutan |
| `face_detector_model_path` | tidak | `assets/models/face_detection_short_range.tflite` | Model deteksi wajah |
| `mask_model_path` | tidak | `assets/models/face_mask.tflite` | Model lower-face/mask |
| `face_thresholds` | tidak | lihat contoh | Ambang visibilitas wajah |
| `validation_window_ms` | tidak | `1800` | Jendela evaluasi multi-frame |
| `min_validation_frames` | tidak | `5` | Jumlah frame minimum |
| `pass_ratio` | tidak | `0.6` | Rasio frame lulus agar gate dianggap lulus |
| `shadow_mode` | tidak | `false` | Catat keputusan gate tanpa memblokir |
| `notifications_enabled` | tidak | `true` | Aktifkan notifikasi operasional |
| `ntfy_url` / `ntfy_topic` | tidak | `https://ntfy.sh/` / `kiosK2` | Kanal notifikasi |
| `request_timeout_ms` | tidak | `8000` | Timeout permintaan CRM |
| `max_get_retries` | tidak | `2` | Retry maksimum untuk `GET` (bukan `PUT`) |
| `manual_entry_enabled` | tidak | `true` | Aktifkan penangkapan input manual/scanner HID di layar idle (input tersembunyi) |
| `manual_entry_visible` | tidak | `false` | Tampilkan field input kode yang terlihat di layar idle untuk pengujian tanpa scanner; hanya berlaku jika `manual_entry_enabled=true` |
| `face_landmark_labels` | tidak | `false` | Gambar titik + label landmark (mata, hidung, mulut) di overlay kamera untuk teknisi |
| `face_overlay_enabled` | tidak | `false` | Tampilkan kotak wajah (+label landmark bila aktif) di overlay kamera; badge status wajah tetap live |
| `tls_skip_verify` | tidak | `false` | Lewati verifikasi sertifikat TLS untuk semua permintaan HTTPS aplikasi (tidak aman; hanya untuk darurat) |

## Tes koneksi & login

Tombol **Test** di samping **Buka File Log** (halaman konfigurasi) mencoba
koneksi dan Basic Auth memakai nilai form yang sedang diisi (`crm_base_url`,
`username`, `password`, dan switch `tls_skip_verify`) lewat
`GET /api/kiosk/carousel`. Hasil tampil di bawah tombol: berhasil (HTTP 200),
login gagal (401/403), HTTP error lain, atau gagal terhubung/timeout. Tes ini
tidak menyimpan config; tekan **Simpan Config** lalu **Restart Now** untuk
menerapkan.

## Preview kamera

Kartu **Kamera** di halaman konfigurasi memuat `camera_index`,
`camera_width`, `camera_height`, switch `camera_mirror`, dan tombol **Preview
Kamera**. Tombol membuka modal berisi preview kamera aktif; stream preview
hanya dinyalakan saat modal terbuka dan saat layar check-in membutuhkan kamera
(device USB tetap terbuka agar aktivasi cepat). Perubahan setting kamera
berlaku setelah **Simpan Config + Restart**.

## Scanner serial

Jika scanner memakai mode serial, isi `scanner_port` dan `scanner_baud_rate`:

```json
{
  "scanner_port": "COM7",
  "scanner_baud_rate": 9600
}
```

Kiosk membuka port dengan konfigurasi 8 data bit, no parity, 1 stop bit, dan
tanpa flow control. Scanner harus mengirim akhiran CR dan/atau LF setelah kode
QR. Jika `scanner_port` kosong atau `null`, kiosk memakai input HID/keyboard.

## Halaman config di perangkat

Operator dapat membuka halaman konfigurasi dari layar idle dengan menap jam
10 kali. Jeda antar tap maksimal 400 ms; jika lebih lama, hitungan diulang.
Halaman ini berdiri sendiri, bukan modal. Setelah simpan berhasil, tombol
**Restart Now** tersedia untuk menjalankan ulang aplikasi.

Saat halaman config terbuka, scanner dan video carousel dijeda, lalu aktif
kembali setelah halaman ditutup.

Config hasil edit disimpan di:

```text
Windows: %LOCALAPPDATA%\AREA31 Kiosk\kiosk_config.json
Linux:   <application support>/AREA31 Kiosk/kiosk_config.json
```

Urutan pembacaan:

```text
KIOSK_CONFIG -> config user -> config working directory/exe
```

Upgrade installer tetap menulis seed di `config/kiosk_config.json`, tetapi
config user yang sudah ada tetap dipakai karena prioritasnya lebih tinggi.

## Kamera Linux

Linux memakai kamera UVC asli secara default. Agar user kiosk dapat membuka
device USB, pasang aturan udev yang dicetak oleh:

```bash
./tools/setup_uvc_linux.sh
```

`camera_index` mengikuti urutan perangkat UVC yang terdeteksi, bukan path
`/dev/videoN`. Jika indeks melebihi jumlah perangkat, kiosk memakai perangkat
terakhir. `camera_width` dan `camera_height` menjadi target mode; kiosk
memprioritaskan MJPEG lalu mode terdekat yang berhasil mengalirkan frame.

Library `blobs/libtensorflowlite_c-linux.so` ikut dibundel untuk deteksi
wajah. Untuk memaksa kamera dan detektor demo tanpa hardware:

```bash
fvm flutter run -d linux \
  --dart-define=KIOSK_DEMO=true \
  --dart-define=KIOSK_CONFIG=config/kiosk_config.linux.json
```

## Media sambutan

`welcome_media` memutar beberapa slide berurutan di layar idle. Setiap slide:

```json
{
  "source": "assets/video/intro.mp4",
  "poster": "assets/images/intro_poster.jpg",
  "title": "Welcome to AREA31",
  "subtitle": "Scan your pass to get started",
  "duration_ms": 12000
}
```

| Field | Wajib | Default | Keterangan |
|---|---|---|---|
| `source` | ya | - | Path aset (`assets/...`), `file://`, `http(s)://`, atau path absolut |
| `poster` | tidak | - | Gambar saat loading/transisi/gagal; mendukung format yang sama |
| `title` / `subtitle` | tidak | teks bawaan | Overlay di kartu video |
| `duration_ms` | tidak | `12000` | Lama slide, minimal `3000` |

Aturan:

- Sumber aset harus diawali `assets/`; path relatif lain ditolak.
- `file://` dan path absolut (`D:\kiosk\a.mp4`, `/srv/kiosk/a.mp4`) dianggap wewenang admin kiosk.
- Video HTTP yang gagal diputar diganti poster lalu dilewati setelah 5 detik.
- Jika `welcome_media` tidak ada atau array kosong, kiosk memakai `welcome_video_path` sebagai satu slide.
- Jika `welcome_media` berisi minimal satu slide valid, `welcome_video_path` diabaikan.

## Pemetaan dari `kiosk.ini` lama

| `kiosk.ini` | JSON baru | Catatan |
|---|---|---|
| `[point] url` | `crm_base_url` | Wajib |
| `[auth] username` | `username` | Kredensial perangkat |
| `[auth] password` | `password` | Kredensial perangkat |
| `[com] no` | `scanner_port` | Mis. `COM7` |
| `[timer] home` | `idle_timeout_ms` | Nilai lama dalam milidetik |
| `[general] fullscreen` | `fullscreen` | Boolean |
| `[video] mute` | - | Belum dipetakan; menunggu integrasi media |
| `[taskbar] hide` | - | Menunggu integrasi kiosk Windows |

## Validasi

Konfigurasi ditolak saat startup jika:

- `crm_base_url` bukan URL http/https yang valid;
- `username` diisi tanpa `password` (atau sebaliknya);
- `idle_timeout_ms`, `validation_window_ms`, atau `request_timeout_ms` <= 0;
- `min_validation_frames` < 1;
- `pass_ratio` atau ambang wajah di luar rentang 0..1;
- path model atau video kosong;
- `welcome_media` bukan array, slide bukan objek, `source` kosong/tidak didukung, atau `duration_ms` < 3000.

Pesan kesalahan ditampilkan di layar konfigurasi, bukan crash.
