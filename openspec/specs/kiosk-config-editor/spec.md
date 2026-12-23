# kiosk-config-editor Specification

## Purpose

Menyediakan halaman konfigurasi kiosk yang dapat diakses dari layar idle tanpa editor eksternal, dengan penyimpanan yang aman dan restart terkontrol.

## Requirements

### Requirement: Pembukaan halaman config lewat gesture jam

Dari layar idle, kiosk SHALL membuka halaman konfigurasi setelah jam ditap 10 kali berturut-turut dengan jeda tidak lebih dari 400 ms antar tap. Jeda lebih dari 400 ms SHALL mengulang hitungan dari awal.

#### Scenario: Sepuluh tap valid

- **WHEN** pengguna menap jam 10 kali dengan jeda maksimal 400 ms
- **THEN** kiosk membuka halaman konfigurasi penuh

#### Scenario: Jeda terlalu lama

- **WHEN** pengguna menap jam 5 kali, jeda lebih dari 400 ms, lalu menap 5 kali lagi
- **THEN** hitungan kembali dari awal dan halaman config tidak terbuka

#### Scenario: Gesture di luar idle

- **WHEN** jam ditap saat kiosk tidak berada di layar idle
- **THEN** gesture tidak membuka halaman config

### Requirement: Halaman config berdiri sendiri

Halaman konfigurasi SHALL ditampilkan sebagai halaman penuh, bukan modal atau dialog, dan SHALL menyediakan navigasi kembali ke layar idle tanpa menyimpan perubahan.

#### Scenario: Buka halaman

- **WHEN** gesture pembuka berhasil
- **THEN** kiosk menampilkan halaman config penuh yang menggantikan layar idle

#### Scenario: Kembali tanpa simpan

- **WHEN** pengguna memilih kembali/keluar tanpa menyimpan
- **THEN** kiosk kembali ke idle dan config lama tidak berubah

### Requirement: Field konfigurasi yang dapat diedit

Halaman config SHALL mengubah field operasional minimal: `crm_base_url`, `username`, `password`, `scanner_port`, `scanner_baud_rate`, `camera_index`, `camera_width`, `camera_height`, `fullscreen`, `manual_entry_enabled`, `manual_entry_visible`, dan `idle_timeout_ms`.

#### Scenario: Password disembunyikan

- **WHEN** halaman config menampilkan field password
- **THEN** nilai password tidak ditampilkan sebagai teks biasa sampai pengguna memilih untuk mengungkapkannya

#### Scenario: Nilai tidak valid

- **WHEN** pengguna mengisi URL atau angka yang tidak valid
- **THEN** kiosk menampilkan pesan validasi per field dan tidak menyimpan config

### Requirement: Penyimpanan config aman

Operasi simpan SHALL memvalidasi config lengkap terlebih dahulu, membuat backup config lama, lalu menulis file baru secara atomik. Kegagalan menulis SHALL mempertahankan config lama dan menampilkan pesan error.

#### Scenario: Simpan berhasil

- **WHEN** semua field valid dan penulisan berhasil
- **THEN** config baru tersimpan, backup config lama dibuat, dan aplikasi memberi tahu bahwa restart diperlukan

#### Scenario: Simpan gagal

- **WHEN** file config tidak dapat ditulis
- **THEN** config lama tetap dipakai dan halaman config menampilkan pesan kegagalan

#### Scenario: Field lama tidak hilang

- **WHEN** config disimpan dari halaman config
- **THEN** field yang tidak diedit dari config lama tetap dipertahankan

### Requirement: Restart sekarang

Setelah simpan berhasil, halaman config SHALL menyediakan tombol **Restart Now** yang menghentikan proses kiosk dan meluncurkan ulang aplikasi.

#### Scenario: Restart ditekan

- **WHEN** pengguna menekan **Restart Now** setelah simpan berhasil
- **THEN** kiosk menutup sesi saat ini dan menjalankan ulang proses aplikasi

#### Scenario: Restart sebelum simpan

- **WHEN** pengguna menekan **Restart Now** sebelum simpan berhasil
- **THEN** aplikasi tidak restart dan pesan simpan ditampilkan

### Requirement: Input dan media dijeda saat config terbuka

Saat halaman config terbuka, kiosk SHALL menjeda scanner serial/HID dan video carousel agar tidak mengganggu input halaman konfigurasi. Keduanya SHALL dilanjutkan saat halaman config ditutup.

#### Scenario: Halaman config terbuka

- **WHEN** halaman config tampil
- **THEN** scanner tidak memicu scan dan video carousel dijeda

#### Scenario: Halaman config ditutup

- **WHEN** pengguna kembali ke idle
- **THEN** scanner dan video carousel aktif kembali

### Requirement: Gesture bukan autentikasi

Mekanisme tap jam SHALL diperlakukan sebagai pintasan tersembunyi, bukan pembatas akses keamanan.

#### Scenario: Akses diketahui orang lain

- **WHEN** orang lain mengetahui gesture tap jam
- **THEN** halaman config tetap dapat dibuka; perlindungan akses harus dilakukan oleh kontrol lingkungan kiosk

### Requirement: Section update aplikasi

Halaman config SHALL memuat section Update Aplikasi yang menampilkan versi berjalan, status hasil cek terakhir, dan tombol Cek Update serta Download & Install sesuai ketersediaan versi baru; section ini tunduk pada aturan jeda yang sama (scanner dan media dijeda saat halaman terbuka).

#### Scenario: Section tampil

- **WHEN** halaman config dibuka
- **THEN** section Update Aplikasi menampilkan versi berjalan dan tombol Cek Update

#### Scenario: Versi baru tersedia

- **WHEN** cek update menemukan versi lebih tinggi
- **THEN** section menampilkan info versi baru beserta tombol Download & Install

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
