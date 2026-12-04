# Spec Delta

## MODIFIED Requirements

### Requirement: Pesan error CRM

Kiosk SHALL memetakan kegagalan CRM ke pesan yang konsisten: `Failed Connect to Server [1001] !` untuk timeout atau koneksi, `Data Not Found !` untuk HTTP 404, `Permintaan ditolak server [1004] !` untuk HTTP 400 yang tidak dikenali, `Failed to Get Data From Server [1002] !` untuk HTTP lain, `Failed to Get Data From Server [1003] !` untuk respons tidak valid, `Invalid Configuration !` untuk kredensial hilang, dan `Connection Cancelled !` untuk permintaan yang dibatalkan.

#### Scenario: Koneksi gagal

- **WHEN** koneksi ke CRM timeout atau ditolak
- **THEN** layar menampilkan `Failed Connect to Server [1001] !`

#### Scenario: Data tidak ditemukan

- **WHEN** CRM mengembalikan HTTP 404
- **THEN** layar menampilkan `Data Not Found !`

#### Scenario: Permintaan ditolak generik

- **WHEN** CRM mengembalikan HTTP 400 tanpa envelope yang dikenali
- **THEN** layar menampilkan `Permintaan ditolak server [1004] !`

#### Scenario: Respons tidak valid

- **WHEN** CRM mengembalikan body yang bukan objek JSON
- **THEN** layar menampilkan `Failed to Get Data From Server [1003] !`

#### Scenario: Permintaan dibatalkan

- **WHEN** permintaan CRM dibatalkan
- **THEN** layar menampilkan `Connection Cancelled !`

## ADDED Requirements

### Requirement: Rejection visitor dari respons 400

Saat CRM mengembalikan HTTP 400 dengan body JSON yang memuat data visitor, kiosk SHALL memetakan respons tersebut ke penolakan visitor, bukan error generik, dan SHALL menampilkan data visitor pada modal penolakan.

#### Scenario: Visitor sudah check-out

- **WHEN** CRM mengembalikan HTTP 400 dengan `status` berawalan `Your status is` dan data visitor berstatus `out`
- **THEN** kiosk menampilkan modal penolakan yang menyatakan kunjungan sudah ditutup

#### Scenario: Visitor belum divalidasi

- **WHEN** CRM mengembalikan HTTP 400 dengan `status` `Not Validation`
- **THEN** kiosk menampilkan modal penolakan yang menyatakan kunjungan belum divalidasi

#### Scenario: Validasi level satu belum selesai

- **WHEN** CRM mengembalikan HTTP 400 dengan `status` `Not Validation Level One`
- **THEN** kiosk menampilkan modal penolakan yang menyatakan validasi level satu belum selesai

#### Scenario: Body 400 bukan envelope visitor

- **WHEN** CRM mengembalikan HTTP 400 tanpa data visitor yang dapat dibaca
- **THEN** kiosk memakai pemetaan error HTTP, bukan modal penolakan visitor

### Requirement: Kode visitor tidak ditemukan

Saat CRM mengembalikan HTTP 400 dengan `status` `ERROR` dan data kosong, kiosk SHALL menampilkan pesan bahwa kode visitor tidak ditemukan.

#### Scenario: Kode tidak ada

- **WHEN** CRM mengembalikan `status` `ERROR` dengan `data` kosong
- **THEN** layar menampilkan pesan kode visitor tidak ditemukan

### Requirement: Autentikasi perangkat gagal

Saat CRM mengembalikan HTTP 400 dengan `status` `Not Authentication`, kiosk SHALL menampilkan pesan bahwa autentikasi perangkat gagal.

#### Scenario: Kredensial ditolak

- **WHEN** CRM mengembalikan `status` `Not Authentication`
- **THEN** layar menampilkan pesan autentikasi perangkat gagal
