# Spec Delta: kiosk-runtime

## MODIFIED Requirements

### Requirement: Redaksi log

Log terstruktur SHALL meredaksi nilai untuk kunci yang mengandung `password`, `username`, `authorization`, `token`, `secret`, `photo`, `credential`, `apikey`, atau `api_key`, serta string yang lebih panjang dari 256 karakter. Lapisan CRM MUST NOT mencatat body respons mentah; cukup catat URL, status code, dan kind error.

#### Scenario: Log memuat kredensial

- **WHEN** log menulis field `password` atau `authorization`
- **THEN** nilainya diganti dengan penanda redaksi

#### Scenario: Log memuat foto

- **WHEN** log menulis field yang mengandung `photo`
- **THEN** nilainya diganti dengan penanda redaksi

#### Scenario: CRM mencatat tanpa body

- **WHEN** GET/PUT CRM selesai atau gagal
- **THEN** log hanya berisi URL, status, dan kind tanpa body respons

### Requirement: Media sambutan dan audio prompt

Media sambutan SHALL diputar dari daftar `welcome_media` secara berurutan sesuai `duration_ms` item config, tanpa suara, berulang, dan dijeda di luar fase idle. Item carousel API tanpa durasi memakai 12 detik.

#### Scenario: Kembali ke idle

- **WHEN** kiosk kembali ke layar idle
- **THEN** pemutaran media sambutan dilanjutkan dari slide terakhir yang aktif

#### Scenario: Meninggalkan idle

- **WHEN** kiosk berpindah dari idle ke layar lain
- **THEN** media sambutan dijeda

#### Scenario: Slide berikutnya

- **WHEN** durasi slide aktif telah tercapai
- **THEN** kiosk beralih ke slide berikutnya dan kembali ke slide pertama setelah slide terakhir

#### Scenario: Media gagal dimuat

- **WHEN** satu slide gagal dimuat atau diputar
- **THEN** kiosk menampilkan poster slide tersebut, melanjutkan ke slide berikutnya setelah jeda singkat, dan tidak menghentikan alur kiosk

#### Scenario: Semua media gagal

- **WHEN** seluruh slide gagal dimuat
- **THEN** layar idle menampilkan latar statis dan kiosk tetap menerima input scan

#### Scenario: Sukses check-out

- **WHEN** check-out berhasil
- **THEN** kiosk memutar audio prompt check-out

#### Scenario: Error karena deteksi wajah

- **WHEN** pesan error berkaitan dengan model atau deteksi wajah
- **THEN** kiosk memutar audio `noface.mp3`, selain itu audio `connection_failed.mp3`

#### Scenario: Durasi config

- **WHEN** item config memuat `duration_ms` 8000
- **THEN** image tampil 8 detik sesuai config
