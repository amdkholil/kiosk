# Spec Delta

## ADDED Requirements

### Requirement: Mirroring preview kamera dapat diatur

Jika `camera_mirror` bernilai `true`, kiosk SHALL menampilkan preview kamera
dan frame analisis live dalam kondisi mirror horizontal; jika `false`,
keduanya tampil tanpa mirror. Overlay wajah SHALL tetap sejajar dengan preview.

#### Scenario: Mirroring aktif

- **WHEN** `camera_mirror` bernilai `true` dan kamera aktif
- **THEN** preview dan frame analisis live tampil mirror horizontal dengan overlay wajah sejajar

#### Scenario: Mirroring nonaktif

- **WHEN** `camera_mirror` bernilai `false` dan kamera aktif
- **THEN** preview dan frame analisis live tampil tanpa mirror

### Requirement: Foto capture tidak ikut mirror

Foto check-in yang dikirim ke CRM MUST NOT ikut di-mirror oleh `camera_mirror`;
rotasi dan orientasi vertikal kamera tetap dipertahankan.

#### Scenario: Capture saat mirroring aktif

- **WHEN** `camera_mirror` bernilai `true` dan pengunjung menekan Check In
- **THEN** foto yang dikirim ke CRM berorientasi asli tanpa mirror horizontal
