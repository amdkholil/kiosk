# live-face-overlay Specification

## Purpose

Menampilkan status wajah dan lokasi wajah secara live di layar verifikasi agar pengunjung mendapat umpan balik sebelum capture, tanpa mengubah keputusan gate capture.

## Requirements

### Requirement: Analisis frame live maksimal 3 FPS

Saat layar verifikasi aktif, kiosk SHALL menganalisis frame kamera terbaru paling banyak 3 kali per detik; frame yang lebih lama SHALL dibuang dan inferensi baru MUST NOT dimulai bila inferensi sebelumnya belum selesai. Saat fase `capturing`, analisis live SHALL dijeda dan menampilkan hasil terakhir agar tidak dobel inferensi dengan capture.

#### Scenario: Analisis dibatasi 3 FPS

- **WHEN** layar verifikasi aktif dan kamera menghasilkan frame lebih cepat dari 3 FPS
- **THEN** kiosk hanya memproses frame terbaru dengan interval sekitar 333 ms

#### Scenario: Inferensi masih berjalan

- **WHEN** timer berikutnya tiba tetapi inferensi sebelumnya belum selesai
- **THEN** kiosk melewati frame tersebut dan tidak menumpuk inferensi

#### Scenario: Meninggalkan layar verifikasi

- **WHEN** kiosk kembali ke idle atau menampilkan modal status
- **THEN** analisis frame live berhenti

#### Scenario: Capture otomatis berjalan

- **WHEN** fase `capturing` dimulai
- **THEN** analisis live dijeda, badge/box menampilkan hasil terakhir, dan dilanjutkan setelah `validating` selesai

### Requirement: Badge status wajah live

Badge kanan atas layar verifikasi SHALL menggantikan teks `FACE CHECK` dengan `FACE OK`, `FACE COVERED`, atau `NO FACE` berdasarkan hasil analisis terbaru.

#### Scenario: Wajah jelas dan tidak tertutup

- **WHEN** wajah terdeteksi, kedua mata terlihat, dan lower face tidak tertutup
- **THEN** badge menampilkan `FACE OK` dengan warna hijau

#### Scenario: Wajah terdeteksi tetapi tertutup

- **WHEN** wajah terdeteksi tetapi mata atau lower face tidak memenuhi ambang
- **THEN** badge menampilkan `FACE COVERED` dengan warna peringatan

#### Scenario: Wajah tidak terdeteksi

- **WHEN** detektor tidak menemukan wajah pada frame terbaru
- **THEN** badge menampilkan `NO FACE`

#### Scenario: Belum ada hasil analisis

- **WHEN** layar verifikasi baru dibuka dan belum ada hasil analisis
- **THEN** badge menampilkan `NO FACE` sampai hasil pertama tersedia

### Requirement: Bounding box mengikuti wajah

Jika wajah terdeteksi, kiosk SHALL menggambar bounding box di atas preview yang mengikuti posisi wajah; jika tidak ada wajah, bounding box MUST NOT ditampilkan.

#### Scenario: Wajah terdeteksi

- **WHEN** hasil analisis memuat kotak wajah
- **THEN** kiosk menggambar kotak pada posisi wajah di preview

#### Scenario: Wajah tidak terdeteksi

- **WHEN** hasil analisis tidak memuat wajah
- **THEN** tidak ada kotak wajah yang digambar

#### Scenario: Preview di-crop atau dimirror

- **WHEN** preview memakai `BoxFit.cover` atau mirroring kamera
- **THEN** kotak wajah tetap sejajar dengan wajah yang terlihat

### Requirement: Overlay bersifat informatif

Status dan bounding box live MUST NOT mengirim data ke CRM, menyimpan foto, atau memblokir aksi; keputusan check-in/check-out tetap ditentukan gate capture.

#### Scenario: Overlay menunjukkan FACE COVERED

- **WHEN** badge menampilkan `FACE COVERED`
- **THEN** pengunjung tetap dapat menekan aksi utama dan gate capture yang menentukan hasil akhir

#### Scenario: Overlay tidak menyimpan foto

- **WHEN** analisis live berjalan
- **THEN** frame yang diproses tidak disimpan atau dikirim ke CRM

### Requirement: Kinerja analisis live

Analisis live SHALL memakai frame terbaru tanpa antrean frame, dan SHALL berhenti memproses ketika kamera tidak siap atau layar verifikasi tidak aktif.

#### Scenario: Kamera tidak siap

- **WHEN** kamera belum siap atau terputus
- **THEN** analisis live berhenti dan badge menampilkan `NO FACE`

#### Scenario: Frame menumpuk

- **WHEN** pemrosesan lebih lambat dari interval 3 FPS
- **THEN** kiosk hanya memakai frame terbaru dan tidak menyimpan antrean frame lama

### Requirement: Overlay wajah dapat dimatikan

Jika `face_overlay_enabled` mati (default), kiosk menyembunyikan kotak wajah (termasuk titik dan label landmark) tetapi badge status wajah tetap live (`FACE DETECTED`/`NO FACE`). Analisis live tetap jalan untuk badge; gate capture tetap berjalan normal karena jalurnya terpisah dari overlay.

#### Scenario: Overlay dimatikan tetapi wajah terdeteksi

- **WHEN** `face_overlay_enabled=false` dan wajah terdeteksi
- **THEN** badge menampilkan `FACE DETECTED` dan tidak ada kotak wajah

#### Scenario: Overlay diaktifkan

- **WHEN** `face_overlay_enabled=true`
- **THEN** kotak wajah tampil; titik dan label landmark tampil bila `face_landmark_labels` aktif

### Requirement: Label landmark opsional untuk teknisi

Jika `face_landmark_labels` aktif, kiosk SHALL menggambar titik beserta label teks (mata kiri, mata kanan, hidung, mulut) pada posisi landmark dari analisis terbaru; jika mati (default), hanya badge dan bounding box yang tampil. Titik tanpa koordinat valid MUST NOT digambar dan tidak mengubah keputusan gate.

#### Scenario: Setting aktif dengan landmark tersedia

- **WHEN** `face_landmark_labels=true` dan analisis terbaru memuat titik landmark valid
- **THEN** overlay menampilkan titik dan label teksnya sejajar posisi wajah

#### Scenario: Setting mati

- **WHEN** `face_landmark_labels=false`
- **THEN** overlay tidak menampilkan titik maupun label landmark
