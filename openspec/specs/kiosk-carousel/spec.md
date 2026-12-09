# kiosk-carousel Specification

## Purpose

Menyinkronkan carousel media sambutan dari API ke cache lokal dan menampilkannya di layar idle sebagai slide image/video, dengan perilaku tetap stabil saat jaringan atau server bermasalah.

## Requirements

### Requirement: Sinkronisasi daftar carousel

Kiosk SHALL mengambil daftar carousel dari `GET {crm_base_url}api/kiosk/carousel` memakai Basic Auth perangkat, dan SHALL membaca field `id`, `media_url`, `media_type`, `title`, `subtitle`, serta `updated_at` dari setiap item `results`.

#### Scenario: Sinkronisasi berhasil

- **WHEN** endpoint carousel mengembalikan HTTP 200 dengan `results` berisi item valid
- **THEN** kiosk menyimpan seluruh item ke cache lokal dan memakai cache tersebut untuk layar idle

#### Scenario: Media URL relatif

- **WHEN** `media_url` berupa path relatif seperti `/media/...`
- **THEN** kiosk me-resolve URL tersebut terhadap `crm_base_url` sebelum mengunduh

#### Scenario: Media URL absolut

- **WHEN** `media_url` berupa URL `http` atau `https` absolut
- **THEN** kiosk mengunduh langsung dari URL tersebut

#### Scenario: Autentikasi API

- **WHEN** kiosk meminta daftar carousel
- **THEN** permintaan memakai Basic Auth perangkat yang sama dengan CRM dan kredensial tidak boleh masuk log

### Requirement: Cache lokal sebagai sumber tampilan

Kiosk SHALL menyimpan item carousel di database lokal dan layar idle SHALL menampilkan data dari database tersebut, bukan langsung dari respons API.

#### Scenario: Startup dengan cache

- **WHEN** kiosk mulai dan database lokal berisi item carousel
- **THEN** layar idle menampilkan item cache tanpa menunggu respons API

#### Scenario: Cache kosong

- **WHEN** kiosk mulai dan database lokal belum berisi item
- **THEN** layar idle memakai `welcome_media` dari config sebagai fallback sampai sinkronisasi berhasil

#### Scenario: API gagal

- **WHEN** sinkronisasi gagal karena jaringan, autentikasi, atau server error
- **THEN** cache lama tetap dipakai dan layar idle tidak kosong

#### Scenario: API mengembalikan list kosong

- **WHEN** sinkronisasi berhasil tetapi `results` kosong
- **THEN** kiosk mempertahankan cache yang sudah ada

### Requirement: Jadwal sinkronisasi per jam

Kiosk SHALL menjalankan sinkronisasi saat startup dan setiap awal jam dinding berikutnya.

#### Scenario: Startup

- **WHEN** aplikasi selesai memuat cache
- **THEN** kiosk memulai sinkronisasi carousel di background

#### Scenario: Awal jam berikutnya

- **WHEN** waktu perangkat mencapai awal jam berikutnya
- **THEN** kiosk menjalankan sinkronisasi lagi tanpa menghentikan slide yang sedang tampil

#### Scenario: Perangkat tidur atau timer tertunda

- **WHEN** sinkronisasi terjadwal terlewat karena perangkat tidak aktif
- **THEN** kiosk menjalankan sinkronisasi pada kesempatan berikutnya tanpa menunggu satu jam penuh

### Requirement: Unduhan media lokal

Kiosk SHALL mengunduh file media ke storage lokal dan menyimpan path lokal di cache; unduhan baru SHALL dijalankan bila item belum punya file lokal atau `updated_at` berubah.

#### Scenario: Item baru

- **WHEN** item dengan `id` baru diterima
- **THEN** kiosk mengunduh media ke file lokal dan menyimpan path-nya

#### Scenario: Item berubah

- **WHEN** item yang sama diterima dengan `updated_at` berbeda
- **THEN** kiosk mengunduh versi baru, mengganti file lama secara atomik, dan memperbarui cache

#### Scenario: Item tidak berubah

- **WHEN** item yang sama diterima dengan `updated_at` sama dan file lokal masih ada
- **THEN** kiosk tidak mengunduh ulang media

#### Scenario: File lokal hilang

- **WHEN** cache menunjuk file lokal yang sudah tidak ada
- **THEN** kiosk mengunduh ulang media sebelum menampilkan slide tersebut

#### Scenario: Unduhan gagal

- **WHEN** satu file media gagal diunduh
- **THEN** item lama dengan file valid tetap dipakai bila ada; item baru yang gagal tidak ditampilkan

### Requirement: Pembersihan cache

Kiosk SHALL menghapus item database dan file lokal yang tidak lagi ada di daftar API setelah sinkronisasi berhasil.

#### Scenario: Item dihapus dari API

- **WHEN** sinkronisasi berhasil dan sebuah `id` tidak lagi ada di `results`
- **THEN** item tersebut dihapus dari database dan file lokalnya dihapus

#### Scenario: Sinkronisasi gagal

- **WHEN** sinkronisasi gagal
- **THEN** tidak ada item atau file cache yang dihapus

### Requirement: Pemutaran slide image dan video

Layar idle SHALL menampilkan slide sesuai `media_type`; image SHALL tampil selama 12 detik, video SHALL diputar penuh, dan carousel SHALL berlanjut ke slide berikutnya secara berurutan dan berulang.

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

### Requirement: Penyimpanan lokal aman

File database dan media SHALL disimpan di direktori application support pengguna, dan unduhan SHALL memakai file sementara sebelum dipindahkan ke path final.

#### Scenario: Penulisan file

- **WHEN** kiosk menyimpan database atau media
- **THEN** file ditulis di application support directory yang dapat ditulis oleh user kiosk

#### Scenario: Unduhan terputus

- **WHEN** unduhan media terputus di tengah proses
- **THEN** file final lama tidak rusak dan file sementara yang tidak selesai tidak dipakai sebagai slide
