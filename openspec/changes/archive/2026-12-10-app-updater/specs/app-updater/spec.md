# app-updater Specification

## Purpose

Memungkinkan operator memeriksa, mengunduh, dan menjalankan installer versi baru dari dalam aplikasi memakai artifact GitHub Releases yang sudah ada, dengan verifikasi integritas sebelum instalasi.

## ADDED Requirements

### Requirement: Cek versi terbaru

Kiosk SHALL dapat memeriksa versi terbaru ke GitHub Releases API publik dan SHALL membandingkan hasilnya dengan versi aplikasi berjalan memakai perbandingan semver.

#### Scenario: Versi sama

- **WHEN** operator menekan Cek Update dan versi terbaru sama dengan versi berjalan
- **THEN** kiosk menampilkan status sudah versi terbaru beserta nomor versinya

#### Scenario: Versi baru tersedia

- **WHEN** versi terbaru lebih tinggi dari versi berjalan
- **THEN** kiosk menampilkan nomor versi baru, catatan rilis, dan ukuran file beserta tombol Download & Install

#### Scenario: Pemeriksaan gagal

- **WHEN** API tidak dapat dihubungi atau respons tidak valid
- **THEN** kiosk menampilkan pesan gagal yang dapat ditindaklanjuti dan MUST NOT mengubah status versi tersimpan

### Requirement: Download dan verifikasi

Kiosk SHALL mengunduh setup exe versi baru ke folder temp, SHALL memverifikasi SHA256 terhadap checksum yang dipublish CI, dan SHALL menolak file yang checksum-nya tidak cocok.

#### Scenario: Download dan checksum cocok

- **WHEN** operator menekan Download & Install dan checksum terverifikasi
- **THEN** kiosk melanjutkan ke peluncuran installer

#### Scenario: Checksum tidak cocok

- **WHEN** checksum file tidak sama dengan yang dipublish
- **THEN** kiosk menghapus file, menampilkan peringatan integritas, dan MUST NOT menjalankan installer

#### Scenario: Download gagal

- **WHEN** unduhan terputus atau gagal
- **THEN** kiosk menampilkan pesan gagal dan file parsial dibuang

### Requirement: Luncurkan installer dan keluar

Setelah file terverifikasi, kiosk SHALL menjalankan installer lalu keluar agar instalasi berjalan; persetujuan UAC dan wizard instalasi tetap di tangan operator.

#### Scenario: Installer diluncurkan

- **WHEN** file terverifikasi dan operator menyetujui tahap akhir
- **THEN** kiosk menjalankan setup exe dan menutup aplikasinya sendiri

#### Scenario: Installer dibatalkan operator

- **WHEN** operator membatalkan UAC atau wizard
- **THEN** aplikasi yang sudah exit tidak berjalan lagi sampai dibuka manual; tidak ada perubahan state kiosk

### Requirement: Batasan platform

Updater SHALL aktif di Windows; di platform tanpa artifact paket, tombol update SHALL nonaktif dengan penjelasan.

#### Scenario: Berjalan di Linux

- **WHEN** halaman update dibuka di Linux tanpa artifact paket
- **THEN** tombol update nonaktif dan menampilkan alasan platform belum didukung
