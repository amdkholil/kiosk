# Spec Delta: kiosk-runtime

## MODIFIED Requirements

### Requirement: Inisialisasi kamera

Kiosk SHALL init kamera saat startup memakai `camera_index` dan target `camera_width` x `camera_height`. Jika gagal, preview kosong tanpa hentikan app. Kiosk SHALL retry otomatis dan sediakan aksi `Coba lagi`. Pesan SHALL bedakan tidak ditemukan, izin ditolak, dan sibuk.

#### Scenario: Kamera tidak ditemukan

- **WHEN** tidak ada kamera yang terdeteksi
- **THEN** kiosk tetap berjalan, preview kamera kosong, dan status kamera tidak siap

#### Scenario: Indeks kamera di luar jangkauan

- **WHEN** `camera_index` lebih besar dari jumlah kamera yang tersedia
- **THEN** kiosk memakai kamera terakhir yang tersedia

#### Scenario: Preset resolusi

- **WHEN** aplikasi berjalan di Windows dan `camera_width` bernilai 640, 1280, atau lebih besar dari 1280
- **THEN** kiosk memilih mode UVC yang paling mendekati resolusi tersebut

#### Scenario: Pemilihan mode kamera

- **WHEN** aplikasi berjalan di Windows atau Linux dan kamera menyediakan beberapa mode
- **THEN** kiosk memilih mode yang paling mendekati `camera_width` x `camera_height`

#### Scenario: Kamera Linux gagal dibuka

- **WHEN** perangkat kamera Linux tidak dapat dibuka karena izin atau gangguan perangkat
- **THEN** kiosk tetap berjalan, preview kosong, dan pesan kesalahan kamera tersedia untuk layar error

#### Scenario: Kamera dipasang setelah gagal

- **WHEN** kamera dipasang setelah startup gagal tanpa restart
- **THEN** retry otomatis berhasil dan preview tampil tanpa restart

#### Scenario: Izin ditolak

- **WHEN** akses USB ditolak karena udev atau permission
- **THEN** layar menampilkan pesan izin dan arahan udev serta tetap menerima scan

#### Scenario: Retry manual

- **WHEN** pengguna menekan `Coba lagi` saat kamera tidak siap
- **THEN** kiosk memulai ulang inisialisasi tanpa restart aplikasi

#### Scenario: Kamera sibuk

- **WHEN** kamera dipakai aplikasi lain
- **THEN** pesan menyebutkan kamera sibuk dan retry tetap dijadwalkan
