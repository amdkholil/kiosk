# Spec Delta

## ADDED Requirements

### Requirement: Switch mirror kamera di halaman config

Halaman konfigurasi SHALL menyediakan switch **Mirror camera preview** yang
mengubah field `camera_mirror`. Nilai switch SHALL tersimpan bersama config
lain saat Simpan Config dan berlaku setelah restart.

#### Scenario: Mirror diaktifkan

- **WHEN** pengguna mengaktifkan switch **Mirror camera preview** lalu menyimpan config
- **THEN** `camera_mirror` tersimpan bernilai `true`

#### Scenario: Nilai lama ditampilkan

- **WHEN** config awal memiliki `camera_mirror` bernilai `true`
- **THEN** switch **Mirror camera preview** tampil dalam keadaan aktif
