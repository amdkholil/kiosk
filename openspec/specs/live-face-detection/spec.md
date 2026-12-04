# live-face-detection Specification

## Purpose

Menampilkan bounding box wajah dan status deteksi secara live memakai detektor wajah ringan, tanpa mengecek masker di loop live.

## Requirements

### Requirement: Analisis wajah live memakai detektor wajah saja

Saat layar verifikasi aktif, kiosk SHALL menganalisis frame kamera terbaru memakai detektor wajah dan MUST NOT menjalankan klasifikasi masker di loop live.

#### Scenario: Layar verifikasi aktif

- **WHEN** layar verifikasi ditampilkan dan kamera siap
- **THEN** kiosk mengambil frame terbaru dan mendeteksi wajah dengan interval maksimal sekitar 3 FPS

#### Scenario: Frame berikutnya tiba saat analisis berjalan

- **WHEN** inferensi sebelumnya belum selesai
- **THEN** kiosk melewati frame tersebut dan tidak menumpuk antrean

#### Scenario: Meninggalkan layar verifikasi

- **WHEN** kiosk kembali ke idle atau menampilkan modal status
- **THEN** analisis live berhenti

### Requirement: Bounding box wajah live

Jika wajah terdeteksi, kiosk SHALL menggambar bounding box yang mengikuti posisi wajah pada preview; jika tidak ada wajah, bounding box MUST NOT ditampilkan.

#### Scenario: Wajah terdeteksi

- **WHEN** detektor menemukan wajah pada frame terbaru
- **THEN** kiosk menampilkan box pada posisi wajah

#### Scenario: Wajah tidak terdeteksi

- **WHEN** detektor tidak menemukan wajah
- **THEN** kiosk tidak menampilkan box dan badge menampilkan `NO FACE`

#### Scenario: Preview di-crop atau dimirror

- **WHEN** preview memakai `BoxFit.cover` atau mirroring kamera
- **THEN** box tetap sejajar dengan wajah yang terlihat

### Requirement: Badge status deteksi live

Badge live SHALL menampilkan `NO FACE` bila wajah tidak terdeteksi dan `FACE DETECTED` bila wajah terdeteksi. Badge MUST NOT menyatakan status masker.

#### Scenario: Belum ada hasil

- **WHEN** layar verifikasi baru dibuka dan belum ada hasil analisis
- **THEN** badge menampilkan `NO FACE`

#### Scenario: Wajah ditemukan

- **WHEN** detektor menemukan wajah
- **THEN** badge menampilkan `FACE DETECTED`

### Requirement: Overlay live tidak memeriksa masker

Analisis live MUST NOT menyimpulkan status masker, dan MUST NOT menahan atau mengubah alur check-in/check-out. Pemeriksaan masker dilakukan pada capture gate saat tombol aksi ditekan.

#### Scenario: Pengunjung memakai masker

- **WHEN** wajah terdeteksi saat live dan pengunjung memakai masker
- **THEN** badge tetap menampilkan `FACE DETECTED` tanpa klaim bebas masker

#### Scenario: Tombol aksi ditekan

- **WHEN** pengunjung menekan Check In atau Check Out
- **THEN** capture gate menjalankan pemeriksaan wajah, mata, dan masker sebelum status dikirim
