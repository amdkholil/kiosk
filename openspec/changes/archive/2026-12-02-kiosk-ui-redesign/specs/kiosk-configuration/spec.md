# Spec Delta

## ADDED Requirements

### Requirement: Daftar media sambutan

Konfigurasi SHALL menerima `welcome_media` berupa array slide, setiap slide memuat `source` wajib dan `poster`, `title`, `subtitle`, `duration_ms` opsional; `duration_ms` default 12000 dan `source` menerima path aset, `file://`, `http://`, `https://`, atau path absolut.

#### Scenario: Beberapa sumber media

- **WHEN** `welcome_media` memuat tiga slide dengan sumber aset, file lokal, dan URL HTTPS
- **THEN** kiosk membaca ketiganya sebagai daftar media sambutan berurutan

#### Scenario: Durasi tidak diisi

- **WHEN** sebuah slide tidak memuat `duration_ms`
- **THEN** slide tersebut memakai durasi 12000 ms

#### Scenario: Poster dan judul tidak diisi

- **WHEN** sebuah slide hanya memuat `source`
- **THEN** kiosk tetap menerima slide tersebut tanpa poster, judul, atau subjudul

### Requirement: Fallback media sambutan

Jika `welcome_media` tidak ada atau berupa array kosong, kiosk SHALL memakai `welcome_video_path` sebagai satu-satunya slide; jika `welcome_media` berisi minimal satu slide valid, kiosk MUST mengabaikan `welcome_video_path`.

#### Scenario: Array tidak ada

- **WHEN** konfigurasi hanya memuat `welcome_video_path`
- **THEN** kiosk memutar satu slide dari path tersebut

#### Scenario: Array kosong

- **WHEN** `welcome_media` bernilai array kosong
- **THEN** kiosk memakai `welcome_video_path`

#### Scenario: Array terisi

- **WHEN** `welcome_media` memuat slide valid dan `welcome_video_path` juga diisi
- **THEN** kiosk hanya memutar slide dari `welcome_media`

### Requirement: Validasi media sambutan

Konfigurasi SHALL ditolak bila `welcome_media` bukan array, sebuah slide bukan objek, `source` kosong atau berskema selain `file`, `http`, `https`, atau path aset, atau `duration_ms` kurang dari 3000; pesan kesalahan SHALL menyebut indeks slide dan nama field.

#### Scenario: Sumber kosong

- **WHEN** slide pertama memuat `source` kosong
- **THEN** konfigurasi ditolak dengan pesan yang menyebut `welcome_media[0].source`

#### Scenario: Skema tidak didukung

- **WHEN** `source` bernilai `ftp://server/video.mp4`
- **THEN** konfigurasi ditolak

#### Scenario: Durasi terlalu pendek

- **WHEN** `duration_ms` bernilai 1000
- **THEN** konfigurasi ditolak dengan pesan yang menyebut `welcome_media` dan `duration_ms`

#### Scenario: Tipe salah

- **WHEN** `welcome_media` bernilai objek, bukan array
- **THEN** konfigurasi ditolak dengan pesan yang menyebut `welcome_media`
