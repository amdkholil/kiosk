# Spec Delta

## MODIFIED Requirements

### Requirement: Layar idle

Layar idle SHALL menampilkan header logo AREA31, kartu video sambutan dengan overlay judul dan subjudul, penanda slide sesuai jumlah media, kartu ajakan scan QR dengan panah menuju area scan, langkah alur, petunjuk lokasi scanner fisik, dan footer bantuan pada kanvas 768x1366.

#### Scenario: Idle ditampilkan

- **WHEN** kiosk berada di fase idle
- **THEN** layar menampilkan header logo, kartu video, kartu scan QR, langkah alur, petunjuk lokasi scanner, dan footer

#### Scenario: Jumlah media berubah

- **WHEN** konfigurasi memuat dua media sambutan
- **THEN** kartu video menampilkan dua penanda slide dan memutar media secara berurutan

### Requirement: Layar verifikasi pengunjung

Layar verifikasi SHALL menampilkan header, preview kamera dengan panduan oval wajah, kartu detail pengunjung berisi nama, perusahaan, status, nomor kunjungan, tujuan, dan lokasi, serta satu tombol aksi utama berlabel `Check In` atau `Check Out` dengan gaya amber.

#### Scenario: Check In tersedia

- **WHEN** pengunjung berstatus `waiting` dan tervalidasi
- **THEN** layar menampilkan data pengunjung dan tombol utama `Check In` bergaya amber terisi

#### Scenario: Check Out tersedia

- **WHEN** pengunjung berstatus `in` dan tervalidasi
- **THEN** layar menampilkan data pengunjung dan tombol utama `Check Out` bergaya outline amber

### Requirement: Layar hasil

Status sukses, ditolak, dan error SHALL tampil sebagai modal overlay di atas layar dasar yang diredupkan; modal sukses menampilkan nama dan waktu, modal ditolak menampilkan alasan dengan aksen merah tanpa teks berkedip, dan modal error menampilkan pesan kegagalan yang dapat ditindaklanjuti.

#### Scenario: Check-in sukses

- **WHEN** status `in` berhasil dikirim
- **THEN** modal sukses tampil di atas layar verifikasi dengan nama pengunjung dan waktu check-in

#### Scenario: Akses ditolak

- **WHEN** pengunjung tidak berhak check-in atau check-out
- **THEN** modal ditolak tampil dengan alasan penolakan dan arahan menghubungi petugas

#### Scenario: Error koneksi

- **WHEN** koneksi CRM gagal
- **THEN** modal error tampil dengan pesan kegagalan dan penyebab yang sesuai

### Requirement: Media sambutan dan audio prompt

Media sambutan SHALL diputar dari daftar `welcome_media` secara berurutan sesuai `duration_ms`, tanpa suara, berulang, dan dijeda di luar fase idle; sumber aset, file, dan HTTP SHALL didukung; kegagalan satu media MUST digantikan poster atau dilewati tanpa menghentikan alur kiosk, dan audio prompt tetap diputar untuk sukses, ditolak, error, dan percobaan ulang.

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
