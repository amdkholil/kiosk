# kiosk-configuration Specification

## Purpose

Mendefinisikan cara kiosk memuat, memberi nilai default, dan memvalidasi konfigurasi perangkat JSON saat startup.

## Requirements

### Requirement: Lokasi file konfigurasi

Kiosk SHALL memuat `config/kiosk_config.json` secara default, dan SHALL menerima path lain melalui `KIOSK_CONFIG`.

#### Scenario: Konfigurasi default

- **WHEN** kiosk dijalankan tanpa `KIOSK_CONFIG`
- **THEN** kiosk membaca `config/kiosk_config.json`

#### Scenario: Konfigurasi alternatif

- **WHEN** kiosk dijalankan dengan `KIOSK_CONFIG` yang menunjuk file lain
- **THEN** kiosk membaca file tersebut sebagai konfigurasi perangkat

### Requirement: Pencarian konfigurasi di folder executable

Jika path relatif tidak ditemukan di working directory, kiosk SHALL mencarinya di folder executable sebelum menampilkan error.

#### Scenario: Shortcut memakai working directory berbeda

- **WHEN** aplikasi dijalankan dari shortcut dan `config/kiosk_config.json` tidak ada di working directory tetapi ada di folder executable
- **THEN** kiosk memakai file dari folder executable

### Requirement: Error konfigurasi saat startup

Jika file tidak ditemukan, JSON rusak, atau validasi gagal, kiosk SHALL menampilkan layar error konfigurasi dan MUST NOT crash.

#### Scenario: File tidak ditemukan

- **WHEN** file konfigurasi tidak ada
- **THEN** kiosk menampilkan pesan bahwa file konfigurasi tidak ditemukan

#### Scenario: JSON rusak

- **WHEN** file konfigurasi bukan JSON yang valid
- **THEN** kiosk menampilkan pesan JSON tidak valid tanpa keluar secara tidak terkendali

#### Scenario: Nilai tidak valid

- **WHEN** salah satu field gagal validasi
- **THEN** kiosk menampilkan pesan yang menyebut field bermasalah

### Requirement: Validasi alamat CRM

`crm_base_url` SHALL wajib diisi, harus berupa URL `http` atau `https` dengan host, dan SHALL dinormalisasi agar diakhiri dengan `/`.

#### Scenario: URL tanpa garis miring akhir

- **WHEN** `crm_base_url` bernilai `https://crm.example.com`
- **THEN** kiosk menormalkannya menjadi `https://crm.example.com/`

#### Scenario: URL tidak valid

- **WHEN** `crm_base_url` tidak memiliki skema atau host, atau memakai skema selain `http` dan `https`
- **THEN** konfigurasi ditolak

### Requirement: Kredensial berpasangan

`username` dan `password` SHALL diisi bersama atau dikosongkan bersama; konfigurasi dengan hanya salah satu field SHALL ditolak.

#### Scenario: Hanya username diisi

- **WHEN** `username` diisi tetapi `password` kosong atau tidak ada
- **THEN** konfigurasi ditolak

#### Scenario: Keduanya kosong

- **WHEN** `username` dan `password` sama-sama kosong atau tidak ada
- **THEN** konfigurasi diterima dan kiosk akan menolak panggilan CRM karena kredensial tidak lengkap

### Requirement: Nilai default field opsional

Field opsional yang tidak ada SHALL memakai default: `version` 1, `scanner_baud_rate` 9600, `idle_timeout_ms` 7000, `camera_index` 0, `camera_width` 640, `camera_height` 480, `fullscreen` true, `validation_window_ms` 1800, `min_validation_frames` 5, `pass_ratio` 0.6, `shadow_mode` false, `notifications_enabled` true, `ntfy_url` `https://ntfy.sh/`, `ntfy_topic` `kiosK2`, `request_timeout_ms` 8000, `max_get_retries` 2, `manual_entry_enabled` true, dan `manual_entry_visible` false.

#### Scenario: Konfigurasi minimal

- **WHEN** file hanya memuat `version`, `crm_base_url`, `username`, dan `password`
- **THEN** seluruh field opsional memakai nilai default di atas

### Requirement: Default ambang wajah

`face_thresholds` SHALL memakai default `min_face_size_ratio` 0.08, `min_detection_confidence` 0.5, `min_eye_contrast` 0.15, `min_lower_face_visibility` 0.35, dan `uncertain_band` 0.6.

#### Scenario: Ambang wajah tidak dikonfigurasi

- **WHEN** `face_thresholds` tidak ada atau hanya memuat sebagian field
- **THEN** field yang tidak ada memakai default masing-masing

### Requirement: Validasi rentang nilai

Konfigurasi SHALL ditolak bila `version` kurang dari 1, `idle_timeout_ms`, `validation_window_ms`, atau `request_timeout_ms` tidak lebih besar dari 0, `min_validation_frames` kurang dari 1, ukuran kamera tidak lebih besar dari 0, `scanner_baud_rate` tidak lebih besar dari 0, `max_get_retries` negatif, `pass_ratio` atau ambang wajah di luar 0 sampai 1, atau path model dan video kosong.

#### Scenario: Timeout nol

- **WHEN** `idle_timeout_ms` bernilai 0
- **THEN** konfigurasi ditolak

#### Scenario: Ambang di luar rentang

- **WHEN** `min_eye_contrast` bernilai 2.0
- **THEN** konfigurasi ditolak

#### Scenario: Path model kosong

- **WHEN** `face_detector_model_path` kosong
- **THEN** konfigurasi ditolak

### Requirement: Tipe nilai konfigurasi

Boolean SHALL menerima `true`, `false`, `1`, `0`, `"1"`, `"0"`, `"true"`, dan `"false"`; angka SHALL menerima nilai numerik; tipe yang tidak sesuai SHALL ditolak.

#### Scenario: Boolean gaya kiosk lama

- **WHEN** `fullscreen` bernilai `1` dan `shadow_mode` bernilai `0`
- **THEN** kiosk membacanya sebagai true dan false

#### Scenario: Tipe boolean tidak dikenal

- **WHEN** `fullscreen` bernilai `"yes"`
- **THEN** konfigurasi ditolak

#### Scenario: Angka berupa teks

- **WHEN** `idle_timeout_ms` bernilai `"7000"`
- **THEN** konfigurasi ditolak karena bukan nilai numerik

### Requirement: Field tidak dikenal diabaikan

Field yang tidak dikenal dalam JSON SHALL diabaikan tanpa menggagalkan startup.

#### Scenario: Field tambahan

- **WHEN** file konfigurasi memuat field yang tidak dipakai aplikasi
- **THEN** kiosk tetap memuat konfigurasi dan mengabaikan field tersebut

### Requirement: Pesan kesalahan menyebut field

Pesan kesalahan konfigurasi SHALL menyebut nama field yang bermasalah dan SHALL ditampilkan di layar konfigurasi.

#### Scenario: Validasi gagal

- **WHEN** `pass_ratio` bernilai 1.5
- **THEN** layar konfigurasi menampilkan pesan yang menyebut `pass_ratio`
