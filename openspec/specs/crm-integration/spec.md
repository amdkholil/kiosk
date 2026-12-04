# crm-integration Specification

## Purpose

Mendefinisikan kontrak HTTP antara kiosk dan CRM untuk mengambil detail pengunjung dan mengirim status check-in atau check-out, termasuk autentikasi, retry, timeout, pembatalan, dan pemetaan error.

## Requirements

### Requirement: Mengambil detail pengunjung

Kiosk SHALL mengambil detail pengunjung melalui `GET {crm_base_url}visitor/api/detail/{kode}` dengan kode yang di-encode dan Basic Auth perangkat.

#### Scenario: Permintaan detail berhasil

- **WHEN** kiosk meminta detail untuk kode `V-001`
- **THEN** kiosk mengirim `GET /visitor/api/detail/V-001` dengan header Basic Auth dan memetakan respons JSON ke data pengunjung

#### Scenario: Kode mengandung karakter khusus

- **WHEN** kode pengunjung mengandung karakter yang tidak aman untuk URL
- **THEN** kiosk meng-encode kode tersebut pada path permintaan

### Requirement: Mengirim status pengunjung

Kiosk SHALL mengirim status melalui `PUT {crm_base_url}visitor/api/{nomorvisit}/status` dengan body `application/x-www-form-urlencoded` berisi `nomorvisit`, `status`, `photo_data`, `checkin_at`, dan `checkout_at`.

#### Scenario: Check-in dikirim

- **WHEN** check-in disetujui
- **THEN** body permintaan memuat `status=in`, foto check-in, `checkin_at` waktu UTC, dan `checkout_at` kosong

#### Scenario: Check-out dikirim

- **WHEN** check-out diminta
- **THEN** body permintaan memuat `status=out`, foto lama, `checkin_at` lama, dan `checkout_at` waktu UTC

#### Scenario: Field opsional tidak tersedia

- **WHEN** salah satu dari `photo_data`, `checkin_at`, atau `checkout_at` tidak tersedia
- **THEN** field tersebut dikirim sebagai string kosong

### Requirement: Kredensial perangkat wajib

Kiosk SHALL menolak panggilan CRM sebelum mengirim request jika `username` atau `password` perangkat belum dikonfigurasi, dan SHALL menampilkan pesan `Invalid Configuration !`.

#### Scenario: Kredensial tidak lengkap

- **WHEN** kiosk mencoba mengambil detail atau mengirim status tanpa kredensial lengkap
- **THEN** tidak ada request jaringan yang dikirim dan layar menampilkan `Invalid Configuration !`

### Requirement: GET diulang pada kegagalan transport

Kiosk SHALL mengulang `GET` yang gagal karena transport hingga `max_get_retries` kali dengan jeda bertahap, tetapi MUST NOT mengulang respons HTTP non-200 atau respons yang tidak valid.

#### Scenario: Timeout sementara pulih

- **WHEN** `GET` pertama mengalami timeout dan percobaan berikutnya berhasil
- **THEN** kiosk memakai respons yang berhasil tanpa menampilkan error

#### Scenario: Respons HTTP non-200

- **WHEN** server mengembalikan status HTTP selain 200
- **THEN** kiosk tidak mengulang permintaan dan memetakan status tersebut ke error

#### Scenario: Batas retry habis

- **WHEN** seluruh percobaan `GET` gagal karena transport
- **THEN** kiosk berhenti mencoba dan menampilkan pesan koneksi gagal

### Requirement: PUT tidak diulang otomatis

Kiosk MUST NOT mengulang `PUT` status secara otomatis untuk mencegah check-in atau check-out ganda.

#### Scenario: PUT mengalami timeout

- **WHEN** `PUT` status mengalami timeout
- **THEN** kiosk hanya mengirim satu permintaan dan menampilkan error

### Requirement: Timeout dan pembatalan

Setiap request SHALL memakai `request_timeout_ms` dan `GET` SHALL dapat dibatalkan; request yang dibatalkan MUST NOT mengubah state kiosk.

#### Scenario: Permintaan melebihi timeout

- **WHEN** server tidak merespons sampai `request_timeout_ms` habis
- **THEN** kiosk menghentikan permintaan dan memetakan hasilnya sebagai timeout

#### Scenario: GET dibatalkan oleh scan baru

- **WHEN** `GET` lama dibatalkan karena pengunjung memindai kode baru
- **THEN** hasil `GET` lama tidak mengubah layar atau data pengunjung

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

### Requirement: Normalisasi data pengunjung

Kiosk SHALL menormalkan status `waiting`, `in`, dan `out` tanpa membedakan huruf besar atau kecil, memetakan nilai status lain ke status tidak dikenal, dan menerima `levelone_validation` sebagai boolean, angka, atau string `true`, `1`, atau `yes`.

#### Scenario: Status dengan huruf besar

- **WHEN** CRM mengembalikan status `WAITING`
- **THEN** kiosk membacanya sebagai status `waiting`

#### Scenario: Validasi berupa angka

- **WHEN** CRM mengembalikan `levelone_validation` bernilai `1`
- **THEN** kiosk membacanya sebagai validasi benar

#### Scenario: Status tidak dikenal

- **WHEN** CRM mengembalikan status `pending`
- **THEN** kiosk membacanya sebagai status tidak dikenal dan menolak akses

### Requirement: Header JSON pada permintaan CRM

Setiap permintaan HTTP ke CRM SHALL mengirim `Accept: application/json` dan `X-Requested-With: XMLHttpRequest`; default diterapkan lapisan transport dan MUST dapat ditimpa pemanggil. PUT status tetap memakai `application/x-www-form-urlencoded`.

#### Scenario: GET detail pengunjung

- **WHEN** kiosk meminta detail pengunjung ke CRM
- **THEN** permintaan membawa `Accept: application/json` dan `X-Requested-With: XMLHttpRequest`

#### Scenario: PUT status

- **WHEN** kiosk mengirim status check-in atau check-out
- **THEN** permintaan membawa kedua header tersebut dan body tetap form-urlencoded

#### Scenario: GET diulang

- **WHEN** GET detail gagal karena transport lalu dicoba ulang
- **THEN** setiap percobaan membawa kedua header tersebut

#### Scenario: Pemanggil menimpa Accept

- **WHEN** pemanggil memberikan header `Accept` sendiri
- **THEN** nilai dari pemanggil yang dikirim, bukan default transport

### Requirement: Checkout ditolak karena restricted area aktif

Saat CRM menolak pengiriman status checkout dengan HTTP 409 dan body JSON berisi `code` `active_restricted_area`, kiosk SHALL menampilkan pesan bahwa checkout diblokir karena visitor masih berada di restricted area, dan SHALL menyarankan checkout area terbatas atau menghubungi petugas.

#### Scenario: Checkout diblokir restricted area

- **WHEN** CRM mengembalikan HTTP 409 dengan `code` `active_restricted_area` saat checkout
- **THEN** kiosk menampilkan `Checkout blocked` dengan pesan `Visitor still has an active restricted area. Please check out the restricted area or contact the security officer.`

#### Scenario: 409 dengan kode lain

- **WHEN** CRM mengembalikan HTTP 409 tanpa kode `active_restricted_area`
- **THEN** kiosk memakai pemetaan error HTTP generik

#### Scenario: Body 409 bukan JSON

- **WHEN** CRM mengembalikan HTTP 409 dengan body yang bukan objek JSON
- **THEN** kiosk tetap menampilkan pemetaan error HTTP generik dan tidak crash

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
