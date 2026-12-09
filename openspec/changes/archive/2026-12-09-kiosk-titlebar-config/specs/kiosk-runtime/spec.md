# Spec Delta

## MODIFIED Requirements

### Requirement: Mode jendela

Jika `fullscreen=true`, jendela SHALL fullscreen, selalu di atas, dan tanpa title bar; jika `false`, jendela SHALL berukuran 768x1366 dan terpusat. Jika `title_bar_visible=true` dan `fullscreen=false`, jendela SHALL menampilkan title bar bawaan sistem operasi. Kegagalan window manager MUST NOT mencegah aplikasi berjalan.

#### Scenario: Mode produksi

- **WHEN** `fullscreen=true`
- **THEN** kiosk tampil fullscreen, selalu di atas, dan tanpa title bar

#### Scenario: Mode jendela untuk demo

- **WHEN** `fullscreen=false`
- **THEN** kiosk tampil sebagai jendela 768x1366 yang terpusat

#### Scenario: Window manager tidak tersedia

- **WHEN** pengaturan jendela gagal
- **THEN** aplikasi tetap dijalankan

#### Scenario: Title bar ditampilkan

- **WHEN** `fullscreen=false` dan `title_bar_visible=true`
- **THEN** kiosk menampilkan title bar bawaan sistem operasi

#### Scenario: Title bar disembunyikan

- **WHEN** `fullscreen=false` dan `title_bar_visible=false`
- **THEN** kiosk tampil tanpa title bar dengan tombol close kustom tetap tersedia

#### Scenario: Fullscreen mengabaikan title bar

- **WHEN** `fullscreen=true` dan `title_bar_visible=true`
- **THEN** kiosk tetap tampil tanpa title bar
