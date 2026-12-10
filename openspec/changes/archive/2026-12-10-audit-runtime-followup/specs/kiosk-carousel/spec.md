# Spec Delta: kiosk-carousel

## MODIFIED Requirements

### Requirement: Pemutaran slide image dan video

Layar idle SHALL menampilkan slide sesuai `media_type`; image API SHALL tampil selama 12 detik, video SHALL diputar penuh, dan carousel SHALL berlanjut berurutan dan berulang. Item `welcome_media` config yang memuat `duration_ms` memakai durasi tersebut; item API tanpa durasi memakai 12 detik.

#### Scenario: Slide image

- **WHEN** slide aktif bertipe `image`
- **THEN** kiosk menampilkan image dari file lokal selama 12 detik lalu lanjut ke slide berikutnya

#### Scenario: Slide video

- **WHEN** slide aktif bertipe `video`
- **THEN** kiosk memutar video dari file lokal sampai selesai lalu lanjut ke slide berikutnya

#### Scenario: Judul dan subjudul

- **WHEN** slide aktif memiliki `title` atau `subtitle`
- **THEN** layar idle menampilkan teks tersebut bersama slide

#### Scenario: Jumlah slide berubah

- **WHEN** sinkronisasi mengubah daftar item saat kiosk idle
- **THEN** carousel memakai daftar baru dan tetap menampilkan satu slide yang valid

#### Scenario: Media rusak

- **WHEN** file media slide gagal dibuka
- **THEN** kiosk menampilkan fallback poster/placeholder dan melanjutkan ke slide berikutnya setelah batas waktu kegagalan

#### Scenario: Durasi config dihormati

- **WHEN** slide berasal dari `welcome_media` config dengan `duration_ms` 8000
- **THEN** image tampil selama 8 detik, bukan 12 detik
