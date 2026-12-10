# manual-code-entry Specification

## Purpose

Mendefinisikan cara kiosk menerima kode pengunjung dari scanner HID atau input manual, baik melalui input tersembunyi untuk produksi maupun input terlihat untuk pengujian tanpa scanner.

## Requirements

### Requirement: Input kode tersembunyi

Ketika layar idle, `manual_entry_enabled=true`, dan `manual_entry_visible=false`, kiosk SHALL memasang input teks tersembunyi berukuran 1x1 di luar area tampak yang otomatis fokus dan mengirim kode saat tombol Enter ditekan.

#### Scenario: Scanner HID mengirim kode

- **WHEN** scanner mengirim karakter kode diikuti Enter saat layar idle
- **THEN** kiosk memulai verifikasi untuk kode tersebut tanpa menampilkan form

#### Scenario: Fokus dipertahankan setelah submit

- **WHEN** kode selesai dikirim dari input tersembunyi
- **THEN** input dibersihkan dan fokus diminta kembali agar scanner berikutnya tetap tertangkap

### Requirement: Input kode terlihat

Ketika layar idle, `manual_entry_enabled=true`, dan `manual_entry_visible=true`, kiosk SHALL menampilkan input kode di bagian bawah kanvas idle dengan hint `Masukkan kode pengunjung` dan tombol `Cari`; tombol Enter dan tombol `Cari` SHALL mengirim kode yang sama.

#### Scenario: Input terlihat tampil

- **WHEN** konfigurasi mengaktifkan input terlihat
- **THEN** layar idle menampilkan field kode dan tombol `Cari` di area bawah kanvas

#### Scenario: Kode dikirim lewat Enter

- **WHEN** penguji mengetik kode dan menekan Enter pada input terlihat
- **THEN** kiosk memulai verifikasi untuk kode tersebut

#### Scenario: Kode dikirim lewat tombol

- **WHEN** penguji mengetik kode dan menekan tombol `Cari`
- **THEN** kiosk memulai verifikasi untuk kode tersebut

#### Scenario: Input kosong

- **WHEN** penguji menekan Enter atau tombol `Cari` tanpa mengisi kode
- **THEN** tidak ada verifikasi yang dimulai dan fokus tetap pada input

#### Scenario: Input dibersihkan setelah submit

- **WHEN** kode berhasil dikirim dari input terlihat
- **THEN** field dikosongkan dan fokus diminta kembali

### Requirement: Input tersembunyi dan terlihat saling eksklusif

Kiosk MUST NOT memasang input tersembunyi dan input terlihat secara bersamaan.

#### Scenario: Input terlihat aktif

- **WHEN** `manual_entry_visible=true`
- **THEN** input tersembunyi tidak dipasang

#### Scenario: Input terlihat nonaktif

- **WHEN** `manual_entry_visible=false`
- **THEN** input tersembunyi dipasang jika input manual diaktifkan

### Requirement: Input manual dapat dinonaktifkan

Ketika `manual_entry_enabled=false`, kiosk MUST NOT memasang input tersembunyi atau input terlihat dan MUST NOT memproses input keyboard sebagai kode pengunjung.

#### Scenario: Input manual dimatikan

- **WHEN** `manual_entry_enabled=false`
- **THEN** layar idle tidak memiliki field kode dan ketikan keyboard tidak memulai verifikasi

### Requirement: Input hanya tersedia di layar idle

Input kode manual SHALL hanya tersedia di layar idle dan MUST NOT ditampilkan di layar verifikasi, validasi, sukses, ditolak, atau error.

#### Scenario: Kiosk masuk ke layar verifikasi

- **WHEN** kode berhasil dikirim dan kiosk berpindah dari idle
- **THEN** input manual tidak lagi terpasang sampai kiosk kembali ke idle

### Requirement: Normalisasi kode manual

Kode dari input manual SHALL di-trim, dan kode kosong atau hanya spasi SHALL diabaikan tanpa memulai verifikasi.

#### Scenario: Kode memiliki spasi di awal dan akhir

- **WHEN** penguji mengirim `  V-001  `
- **THEN** kiosk memverifikasi kode `V-001`

#### Scenario: Kode hanya spasi

- **WHEN** penguji mengirim spasi saja
- **THEN** kiosk tetap di layar idle

### Requirement: Input terlihat adalah opsi debug

`manual_entry_visible` SHALL default `false` dan hanya dipakai untuk pengujian tanpa scanner; tampilan default MUST tetap sesuai paritas Qt.

#### Scenario: Konfigurasi default

- **WHEN** field `manual_entry_visible` tidak diatur
- **THEN** kiosk memakai input tersembunyi dan tampilan idle default tidak berubah

### Requirement: Scanner serial memberi umpan balik resume

Saat scanner serial dikonfigurasi via `scanner_port`, kegagalan buka port saat resume (misal setelah halaman config ditutup) SHALL dicatat sebagai warning dengan nama port dan SHALL membuat status scanner tersedia untuk diagnosis; port yang gagal MUST NOT menghentikan alur kiosk.

#### Scenario: Resume gagal

- **WHEN** halaman config ditutup dan port serial gagal dibuka
- **THEN** warning berisi nama port dicatat dan kiosk tetap berjalan dengan input manual/HID

### Requirement: Batasan decoder serial didokumentasikan

Decoder serial SHALL menerima byte ASCII printable (32-126) dan terminator CR/LF; byte di luar rentang tersebut diabaikan, dan buffer SHALL dibuang saat port di-stop agar scan terpotong tidak terbawa ke sesi berikutnya.

#### Scenario: Karakter non-ASCII

- **WHEN** scanner mengirim byte non-ASCII
- **THEN** byte tersebut diabaikan dan kode ASCII yang lengkap tetap diproses

#### Scenario: Stop membersihkan buffer

- **WHEN** port serial di-stop (misal halaman config dibuka)
- **THEN** buffer parsial dibuang
