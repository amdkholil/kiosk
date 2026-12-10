# Spec Delta: visitor-checkin

## MODIFIED Requirements

### Requirement: Hasil scan lama tidak menimpa scan terbaru

Jika kode baru dipindai sebelum verifikasi sebelumnya selesai, kiosk SHALL membatalkan permintaan lama dan hanya hasil kode terbaru yang boleh mengubah tampilan. Submit basi MUST NOT mengubah phase sesi baru dan MUST NOT menjadwalkan auto-return baru.

#### Scenario: Respons lama datang setelah scan baru

- **WHEN** respons untuk kode lama tiba setelah kode baru mulai diproses
- **THEN** respons lama diabaikan dan tampilan tetap mengikuti hasil kode terbaru

#### Scenario: Submit lama selesai setelah scan baru

- **WHEN** PUT status generasi lama selesai setelah kode baru dipindai dan verifikasi baru berjalan
- **THEN** phase tetap sesi baru dan tidak ada timer reset dari generasi lama

#### Scenario: Scan baru saat submitting

- **WHEN** kode baru dipindai saat fase `submitting` generasi lama
- **THEN** kiosk memulai `verifying` baru dan hasil PUT lama diabaikan kecuali untuk log

#### Scenario: Timer hanya untuk generasi aktif

- **WHEN** timer lama dijadwalkan setelah generasi baru dimulai
- **THEN** timer lama dibatalkan dan hanya timer aktif yang boleh me-reset ke idle
