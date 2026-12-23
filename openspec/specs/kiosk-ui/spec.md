# kiosk-ui Specification

## Purpose

TBD - created by archiving change verify-cancel. Update Purpose after archive.

## Requirements

### Requirement: Aksi batal pada layar verifikasi

Layar verifikasi SHALL menyediakan aksi sekunder `Cancel` yang terpisah dari CTA utama dan mengembalikan kiosk ke idle tanpa mengirim status ke CRM; aksi ini MUST tersembunyi saat capture, validasi, submit, atau modal status tampil.

#### Scenario: Pengunjung membatalkan verifikasi

- **WHEN** layar verifikasi menampilkan CTA dan pengunjung menekan `Cancel`
- **THEN** kiosk kembali ke layar idle, data pengunjung dibersihkan, dan tidak ada request status ke CRM

#### Scenario: Aksi utama tidak tersedia

- **WHEN** kiosk berada di fase capturing, validating, submitting, atau menampilkan modal status
- **THEN** tombol `Cancel` tidak ditampilkan

#### Scenario: Target sentuh dan hierarki

- **WHEN** tombol `Cancel` ditampilkan
- **THEN** tingginya minimal 56 px, bergaya sekunder (bukan CTA utama), dan berlabel jelas

### Requirement: Susunan layar idle

Layar idle SHALL menampilkan header dengan logo AREA31, kartu video sambutan beserta judul dan subjudul slide aktif, penanda slide (dot) yang jumlahnya sama dengan jumlah media sambutan, kartu ajakan scan QR dengan panah menuju area scan, langkah alur, dan footer bantuan.

#### Scenario: Idle dengan beberapa media

- **WHEN** kiosk berada di fase idle dan konfigurasi memuat tiga media sambutan
- **THEN** layar menampilkan header logo, kartu video, tiga penanda slide dengan slide aktif ditandai, kartu scan QR, langkah alur, dan footer

#### Scenario: Idle dengan satu media

- **WHEN** kiosk berada di fase idle dan konfigurasi hanya memuat satu media sambutan
- **THEN** penanda slide tidak ditampilkan dan kartu video tetap tampil

#### Scenario: Media tidak tersedia

- **WHEN** tidak ada media sambutan yang dapat dimuat
- **THEN** kartu video menampilkan poster atau latar statis tanpa menghentikan alur kiosk

### Requirement: Petunjuk lokasi scanner fisik

Layar idle SHALL menampilkan petunjuk tetap bahwa pembaca QR berada di bawah monitor, dengan ikon panah ke bawah dan teks yang menyebut lokasi scanner; petunjuk ini MUST NOT tampil di layar verifikasi.

#### Scenario: Petunjuk tampil di idle

- **WHEN** layar idle ditampilkan
- **THEN** petunjuk "QR SCANNER IS BELOW THE SCREEN" tampil di bagian bawah kanvas

#### Scenario: Petunjuk tidak tampil di verifikasi

- **WHEN** kiosk berada di layar verifikasi
- **THEN** petunjuk lokasi scanner tidak ditampilkan

### Requirement: Susunan layar verifikasi

Layar verifikasi SHALL menampilkan header, preview kamera dengan panduan oval wajah, kartu detail pengunjung berisi nama, perusahaan, status, nomor kunjungan, tujuan, dan lokasi, serta satu tombol aksi utama berlabel `Check In` atau `Check Out` sesuai aksi yang tersedia.

#### Scenario: Pengunjung dapat check-in

- **WHEN** CRM mengembalikan status `waiting` dengan validasi benar
- **THEN** layar verifikasi menampilkan data pengunjung dan tombol utama `Check In`

#### Scenario: Pengunjung dapat check-out

- **WHEN** CRM mengembalikan status `in` dengan validasi benar
- **THEN** layar verifikasi menampilkan data pengunjung dan tombol utama `Check Out`

#### Scenario: Kamera belum siap

- **WHEN** preview kamera belum tersedia
- **THEN** kartu kamera tetap tampil dengan panduan oval dan status kamera yang jelas

### Requirement: Modal overlay status

Status loading, sukses, ditolak, dan error SHALL ditampilkan sebagai modal di atas layar dasar yang tetap terlihat dan diredupkan, bukan sebagai pengganti layar; hanya satu modal SHALL tampil pada satu waktu dan interaksi ke layar dasar MUST NOT diteruskan.

#### Scenario: Loading setelah scan QR

- **WHEN** pengunjung memindai QR dan kiosk meminta detail ke CRM
- **THEN** modal loading tampil di atas layar idle yang diredupkan

#### Scenario: Sukses setelah submit

- **WHEN** pengiriman status check-in atau check-out berhasil
- **THEN** modal sukses tampil di atas layar verifikasi pengunjung

#### Scenario: Ditolak atau error

- **WHEN** akses ditolak atau terjadi kegagalan jaringan/API/konfigurasi
- **THEN** modal ditolak atau error tampil di atas layar idle atau verifikasi yang sedang aktif

#### Scenario: Modal menghalangi sentuhan

- **WHEN** modal sedang tampil dan pengunjung menyentuh area di luar kartu modal
- **THEN** sentuhan tidak memicu aksi pada layar dasar

### Requirement: Isi modal status

Modal SHALL menyampaikan status secara eksplisit: loading menyebut proses yang berjalan, sukses menyebut aksi yang berhasil beserta nama pengunjung, ditolak menyebut alasan penolakan, dan error menyebut pesan kegagalan yang dapat ditindaklanjuti.

#### Scenario: Modal sukses

- **WHEN** check-in berhasil untuk pengunjung bernama Budi Santoso
- **THEN** modal sukses menampilkan judul keberhasilan, nama pengunjung, dan waktu check-in

#### Scenario: Modal ditolak

- **WHEN** status pengunjung `out` atau validasi gagal
- **THEN** modal ditolak menampilkan alasan dan arahan menghubungi petugas

#### Scenario: Modal error

- **WHEN** CRM tidak dapat dihubungi atau konfigurasi tidak valid
- **THEN** modal error menampilkan pesan kegagalan dan kode atau penyebab yang sesuai

### Requirement: Keterbacaan dan target sentuh

Teks isi pada layar kiosk SHALL memiliki rasio kontras sekurang-kurangnya 4.5:1 terhadap latarnya di kedua tema (gelap dan terang), kontrol interaktif sekurang-kurangnya 3:1, dan setiap target sentuh SHALL berukuran sekurang-kurangnya 56x56 pada kanvas 768x1366. Teks aksen kecil di tema terang SHALL memakai amber-800, bukan amber-600.

#### Scenario: Teks sekunder

- **WHEN** teks sekunder ditampilkan di atas permukaan kartu
- **THEN** rasio kontrasnya minimal 4.5:1

#### Scenario: Tombol aksi

- **WHEN** tombol check-in atau check-out ditampilkan
- **THEN** area sentuhnya minimal 56x56 dan labelnya terbaca tanpa mengandalkan warna saja

#### Scenario: Tema terang

- **WHEN** tema terang aktif
- **THEN** teks isi, sekunder, dan redup memenuhi 4.5:1 terhadap permukaan terang dan divider tetap terlihat

#### Scenario: Saklar tema di header idle

- **WHEN** layar idle tampil
- **THEN** ada tombol saklar (visual sekecil font jam, area sentuh 56px) di kiri jam dengan ikon bulan/matahari sesuai tema aktif
