# Spec Delta: kiosk-config-editor

## ADDED Requirements

### Requirement: Section update aplikasi

Halaman config SHALL memuat section Update Aplikasi yang menampilkan versi berjalan, status hasil cek terakhir, dan tombol Cek Update serta Download & Install sesuai ketersediaan versi baru; section ini tunduk pada aturan jeda yang sama (scanner dan media dijeda saat halaman terbuka).

#### Scenario: Section tampil

- **WHEN** halaman config dibuka
- **THEN** section Update Aplikasi menampilkan versi berjalan dan tombol Cek Update

#### Scenario: Versi baru tersedia

- **WHEN** cek update menemukan versi lebih tinggi
- **THEN** section menampilkan info versi baru beserta tombol Download & Install
