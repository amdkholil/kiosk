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
| `scanner_port` | tidak | - | Port scanner serial, mis. `COM7` |
| `scanner_baud_rate` | tidak | `9600` | Baud rate scanner serial |
| `idle_timeout_ms` | tidak | `7000` | Waktu kembali ke layar idle |
| `camera_index` | tidak | `0` | Indeks kamera |
| `camera_width` / `camera_height` | tidak | `640` / `480` | Resolusi kamera |
| `fullscreen` | tidak | `true` | Mode fullscreen |
| `welcome_video_path` | tidak | `assets/video/intro.mp4` | Video sambutan |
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
- path model atau video kosong.

Pesan kesalahan ditampilkan di layar konfigurasi, bukan crash.
