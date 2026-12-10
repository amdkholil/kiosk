# Spec Delta: visitor-checkin

## MODIFIED Requirements

### Requirement: Kembali otomatis ke idle

Setelah layar sukses, ditolak, atau error, kiosk SHALL kembali ke idle setelah `idle_timeout_ms`; pemindaian baru SHALL membatalkan timer kembali otomatis. Dari layar verify (`checkinReady/checkoutReady`) tanpa aksi selama 60 detik, kiosk SHALL kembali ke idle dan membersihkan sesi (privasi).

#### Scenario: Tidak ada interaksi setelah layar akhir

- **WHEN** layar sukses, ditolak, atau error tampil dan tidak ada interaksi sampai `idle_timeout_ms` berlalu
- **THEN** kiosk kembali ke layar idle dan membersihkan sesi sebelumnya

#### Scenario: Pemindaian baru sebelum timeout

- **WHEN** kode baru dipindai sebelum timer kembali otomatis habis
- **THEN** kiosk membatalkan timer lama dan memproses kode baru

#### Scenario: Verify ditinggalkan

- **WHEN** layar verify tampil 60 detik tanpa aksi, scan baru, atau cancel
- **THEN** kiosk kembali ke idle dan menghapus data pengunjung

#### Scenario: Aksi membatalkan timer verify

- **WHEN** pengunjung menekan Check In, Check Out, Cancel, atau memindai kode baru sebelum 60 detik
- **THEN** timer verify dibatalkan dan alur lanjut normal
