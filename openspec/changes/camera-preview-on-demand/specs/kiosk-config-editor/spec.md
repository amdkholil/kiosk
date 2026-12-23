# Spec Delta

## ADDED Requirements

### Requirement: Kartu Kamera terpisah di halaman setting

Halaman konfigurasi SHALL menampilkan konfigurasi kamera pada kartu tersendiri
berjudul **Kamera** yang memuat field `camera_index`, `camera_width`,
`camera_height`, switch `camera_mirror`, tombol **Preview Kamera**, dan
catatan bahwa perubahan berlaku setelah Simpan + Restart. Kartu Basic MUST NOT
memuat field kamera; jarak antar kartu SHALL tetap 24px.

#### Scenario: Kartu Kamera tampil terpisah

- **WHEN** halaman konfigurasi dibuka
- **THEN** field kamera dan tombol Preview Kamera berada di kartu Kamera, bukan di kartu Basic

#### Scenario: Menyimpan konfigurasi kamera

- **WHEN** pengguna mengubah field/switch di kartu Kamera lalu menyimpan config
- **THEN** nilai kamera tersimpan bersama field config lain seperti sebelumnya

### Requirement: Tombol Preview Kamera membuka modal on-demand

Kartu Kamera SHALL menyediakan tombol **Preview Kamera** yang membuka modal
berisi preview kamera aktif rasio 4:3 `contain`, status siap/error, tombol
**Coba lagi** saat error, dan tombol **Tutup**. Modal SHALL mengaktifkan
stream preview saat dibuka dan menghentikannya saat ditutup; menutup modal saat
aktivasi masih berjalan MUST NOT meninggalkan stream menyala. Modal SHALL
mengikuti tema aktif.

#### Scenario: Membuka modal preview

- **WHEN** pengguna menekan tombol Preview Kamera
- **THEN** modal tampil dengan preview kamera aktif dan stream preview dinyalakan

#### Scenario: Menutup modal preview

- **WHEN** pengguna menutup modal preview
- **THEN** stream preview dihentikan dan kiosk tidak menampilkan preview permanen di halaman setting

#### Scenario: Kamera gagal siap di modal

- **WHEN** kamera belum siap atau gagal mengaktifkan preview saat modal dibuka
- **THEN** modal menampilkan pesan error kamera dan tombol Coba lagi

#### Scenario: Tutup saat start masih berjalan

- **WHEN** modal ditutup sebelum aktivasi stream selesai
- **THEN** setelah aktivasi selesai stream langsung dihentikan dan tidak tertinggal menyala
