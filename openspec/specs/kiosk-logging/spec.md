# kiosk-logging Specification

## Purpose

Menyimpan log runtime kiosk ke file harian persisten dengan retensi 7 hari,
redaksi data sensitif, dan pencatatan kegagalan jaringan agar masalah
produksi dapat dilacak tanpa ketergantungan pada console.

## Requirements

### Requirement: Log harian persisten

Kiosk SHALL menulis log ke file harian `kiosk-YYYY-MM-DD.log` di direktori log
aplikasi (`%LOCALAPPDATA%\AREA31 Kiosk\logs\` di Windows,
`~/.local/share/AREA31 Kiosk/logs/` di Linux) dan MUST menambahkan baris ke
file hari yang sama tanpa menimpa isi sebelumnya.

#### Scenario: Baris log pertama hari ini

- **WHEN** kiosk menulis log pada hari yang belum memiliki file log
- **THEN** file `kiosk-YYYY-MM-DD.log` dibuat di direktori log dan berisi baris tersebut

#### Scenario: Baris log berikutnya di hari yang sama

- **WHEN** kiosk menulis log lagi pada hari yang sama
- **THEN** baris baru ditambahkan ke file harian yang sama tanpa menghapus baris sebelumnya

### Requirement: Retensi log 7 hari

Kiosk SHALL menghapus file log harian yang lebih tua dari 7 hari saat startup
dan saat tanggal berganti, dan MUST NOT menghapus file log yang berumur 7 hari
atau kurang.

#### Scenario: File log kedaluwarsa

- **WHEN** kiosk startup dan direktori log berisi `kiosk-YYYY-MM-DD.log` yang tanggalnya lebih tua dari 7 hari
- **THEN** file tersebut dihapus

#### Scenario: File log masih dalam retensi

- **WHEN** kiosk startup dan direktori log berisi file berumur 7 hari atau kurang
- **THEN** file tersebut tetap ada dan tidak diubah

### Requirement: Redaksi dan pembatasan panjang log

Sebelum ditulis, kiosk SHALL meredaksi nilai sensitif (`password`, `username`,
`authorization`, `token`, `secret`, `photo_data`) dan MUST memotong
baris/body yang melebihi batas panjang agar file log tidak membengkak.

#### Scenario: Data sensitif diredaksi

- **WHEN** log memuat data dengan kunci sensitif seperti password atau token
- **THEN** nilai tersebut ditulis sebagai penanda redaksi, bukan nilai asli

#### Scenario: Body respons sangat panjang

- **WHEN** log memuat body respons/baris yang melebihi batas panjang
- **THEN** bagian yang ditulis dipotong dan tidak memuat data mentah lengkap

### Requirement: Logging tidak boleh mengganggu kiosk

Kegagalan membuat direktori, menulis, atau menghapus file log MUST NOT
menghentikan aplikasi, memunculkan error ke pengunjung, atau mengubah alur
kiosk.

#### Scenario: Direktori log tidak dapat ditulis

- **WHEN** direktori log tidak dapat dibuat atau file log gagal ditulis
- **THEN** kiosk tetap berjalan dan mengabaikan kegagalan logging tersebut

### Requirement: Pencatatan error runtime dan kegagalan CRM

Logger SHALL mencatat error runtime yang tidak tertangkap dan kegagalan
transport CRM beserta URL, tipe error transport, durasi permintaan, dan
status code bila ada.

#### Scenario: Permintaan CRM gagal terhubung

- **WHEN** permintaan ke CRM gagal karena koneksi atau timeout
- **THEN** file log harian memuat URL permintaan, tipe kegagalan, dan durasi permintaan

### Requirement: Tombol buka log di halaman konfigurasi

Halaman konfigurasi SHALL menyediakan tombol `Buka File Log` yang membuka file
log harian terbaru dengan aplikasi default OS, atau folder log bila belum ada
file. Kegagalan membuka MUST ditampilkan sebagai pesan error di halaman tanpa
menghentikan aplikasi.

#### Scenario: File log tersedia

- **WHEN** pengguna menekan `Buka File Log` dan file log harian terbaru ada
- **THEN** file log terbaru dibuka dengan aplikasi default OS

#### Scenario: Belum ada file log

- **WHEN** pengguna menekan `Buka File Log` tetapi direktori log belum berisi file harian
- **THEN** folder log dibuka dan direktori dibuat bila belum ada

#### Scenario: Gagal membuka log

- **WHEN** proses membuka file/folder log gagal
- **THEN** halaman konfigurasi menampilkan pesan error dan aplikasi tetap berjalan
