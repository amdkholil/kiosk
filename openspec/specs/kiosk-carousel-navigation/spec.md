# kiosk-carousel-navigation Specification

## Purpose

Mendefinisikan navigasi manual carousel idle lewat gesture geser tanpa mengubah pemutaran otomatis atau sumber media.

## Requirements

### Requirement: Geser horizontal carousel

Layar idle SHALL mengganti slide saat pengguna menggeser kartu hero secara horizontal. Geser ke kiri SHALL memilih slide berikutnya dan geser ke kanan SHALL memilih slide sebelumnya.

#### Scenario: Geser ke kiri

- **WHEN** pengguna menggeser kartu hero ke kiri minimal 80 px dengan gerakan horizontal dominan
- **THEN** carousel menampilkan slide berikutnya

#### Scenario: Geser ke kanan

- **WHEN** pengguna menggeser kartu hero ke kanan minimal 80 px dengan gerakan horizontal dominan
- **THEN** carousel menampilkan slide sebelumnya

#### Scenario: Geser vertikal

- **WHEN** pengguna menggeser kartu hero terutama secara vertikal
- **THEN** slide tidak berubah

#### Scenario: Satu slide

- **WHEN** carousel hanya memuat satu slide
- **THEN** gesture geser tidak mengubah slide

#### Scenario: Wrap-around

- **WHEN** pengguna menggeser ke kanan pada slide pertama atau ke kiri pada slide terakhir
- **THEN** carousel memilih slide di ujung daftar yang lain sesuai arah putaran

### Requirement: Swipe mereset waktu tampil

Setiap perpindahan slide akibat geser SHALL memulai ulang durasi tampil slide tersebut, baik untuk image maupun video.

#### Scenario: Slide image

- **WHEN** pengguna menggeser ke slide image
- **THEN** image tampil selama durasi normal slide image sejak saat geser

#### Scenario: Slide video

- **WHEN** pengguna menggeser ke slide video
- **THEN** video dibuka dari awal dan diputar sampai selesai

### Requirement: Gesture tidak mengubah Autoplay

Gesture geser SHALL tidak mematikan autoplay, mengubah jadwal sinkronisasi, atau mengubah cache carousel.

#### Scenario: Autoplay tetap aktif

- **WHEN** pengguna selesai menggeser slide
- **THEN** carousel tetap berganti otomatis sesuai durasi slide setelah pergantian manual

#### Scenario: Sumber media tetap lokal

- **WHEN** pengguna menggeser slide
- **THEN** kiosk tetap memakai file media dari cache lokal
