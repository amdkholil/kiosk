# Spec Delta: live-face-overlay

## MODIFIED Requirements

### Requirement: Analisis frame live maksimal 3 FPS

Saat layar verifikasi aktif, kiosk SHALL menganalisis frame kamera terbaru paling banyak 3 kali per detik; frame yang lebih lama SHALL dibuang dan inferensi baru MUST NOT dimulai bila inferensi sebelumnya belum selesai. Saat fase `capturing` (capture otomatis berjalan), analisis live SHALL dijeda dan menampilkan hasil terakhir agar tidak dobel inferensi dengan capture.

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
