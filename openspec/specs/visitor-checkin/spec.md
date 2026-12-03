# visitor-checkin Specification

## Purpose

Mendefinisikan alur kiosk dari penerimaan kode pengunjung sampai status check-in atau check-out tersinkron ke CRM, termasuk keputusan akses dan kembali ke layar idle.

## Requirements

### Requirement: Kode pengunjung memulai verifikasi

Kiosk SHALL memulai verifikasi setiap kali menerima kode pengunjung yang tidak kosong, dan SHALL mengabaikan kode kosong atau hanya berisi spasi.

#### Scenario: Kode valid dipindai saat idle

- **WHEN** pengunjung memindai atau mengetik kode yang tidak kosong saat layar idle
- **THEN** kiosk menampilkan layar pemeriksaan dan meminta detail pengunjung ke CRM

#### Scenario: Kode kosong diabaikan

- **WHEN** input kode kosong atau hanya berisi spasi dikirim
- **THEN** kiosk tetap di layar idle dan tidak meminta data ke CRM

#### Scenario: Pemindaian baru menggantikan alur yang sedang berjalan

- **WHEN** kode baru dipindai saat kiosk masih memeriksa kode sebelumnya
- **THEN** kiosk membatalkan pemeriksaan lama dan memulai pemeriksaan untuk kode terbaru

### Requirement: Keputusan akses berdasarkan status dan validasi

Kiosk SHALL mengizinkan Check In hanya untuk status `waiting` dengan `levelone_validation` benar, mengizinkan Check Out hanya untuk status `in` dengan validasi benar, dan menolak akses untuk kombinasi lain.

#### Scenario: Pengunjung menunggu dan tervalidasi

- **WHEN** CRM mengembalikan status `waiting` dan `levelone_validation` benar
- **THEN** kiosk menampilkan data pengunjung dan tombol Check In

#### Scenario: Pengunjung sudah check-in dan tervalidasi

- **WHEN** CRM mengembalikan status `in` dan `levelone_validation` benar
- **THEN** kiosk menampilkan data pengunjung dan tombol Check Out

#### Scenario: Pengunjung sudah check-out

- **WHEN** CRM mengembalikan status `out`
- **THEN** kiosk menampilkan layar akses ditolak

#### Scenario: Pengunjung belum tervalidasi

- **WHEN** CRM mengembalikan status `waiting` atau `in` dengan `levelone_validation` tidak benar
- **THEN** kiosk menampilkan layar akses ditolak

#### Scenario: Status tidak dikenal

- **WHEN** CRM mengembalikan status selain `waiting`, `in`, atau `out`
- **THEN** kiosk menampilkan layar akses ditolak

### Requirement: Check-in memicu capture otomatis

Ketika pengunjung memilih Check In, kiosk SHALL masuk ke fase pengambilan foto dan memicu capture otomatis setelah jeda sekitar 350 ms tanpa tombol ambil foto terpisah.

#### Scenario: Check In ditekan

- **WHEN** pengunjung menekan tombol Check In
- **THEN** kiosk menampilkan frame verifikasi dengan preview kamera, mengambil tepat satu foto setelah sekitar 350 ms, lalu masuk ke validasi foto

### Requirement: Check-out mengirim status tanpa capture baru

Check Out SHALL masuk ke fase capture, mengambil satu foto baru, menjalankan gate visibilitas wajah, lalu mengirim status `out` dengan foto baru, `checkin_at` lama, dan `checkout_at` waktu UTC saat ini.

#### Scenario: Check Out berhasil

- **WHEN** pengunjung yang berstatus `in` menekan tombol Check Out dan foto baru lulus gate
- **THEN** kiosk mengirim status `out` dengan `photo_data` base64 foto baru, `checkin_at` lama, dan `checkout_at` baru

#### Scenario: Check Out memicu capture

- **WHEN** pengunjung menekan tombol Check Out
- **THEN** kiosk menampilkan preview kamera, mengambil tepat satu foto setelah sekitar 350 ms, lalu masuk ke validasi gate

#### Scenario: Gate checkout gagal

- **WHEN** foto checkout dinyatakan gagal dan tidak ada override
- **THEN** kiosk tidak mengirim status ke CRM dan kembali ke layar Check Out

#### Scenario: Gate checkout memberi peringatan

- **WHEN** foto checkout dinyatakan peringatan
- **THEN** kiosk menampilkan umpan balik, tombol coba lagi, dan tombol override tanpa mengirim status

#### Scenario: Override checkout

- **WHEN** petugas memilih override pada peringatan checkout
- **THEN** kiosk mengirim status `out` dengan foto baru yang sudah diambil

### Requirement: Check-in mengirim status dan foto setelah gate

Check In SHALL mengirim status `in`, foto hasil capture, dan `checkin_at` waktu UTC saat ini hanya setelah gate visibilitas lulus, override petugas, atau mode bayangan aktif.

#### Scenario: Gate lulus

- **WHEN** foto check-in dinyatakan lulus oleh gate
- **THEN** kiosk mengirim status `in` beserta foto dan `checkin_at`, lalu menampilkan layar sukses

#### Scenario: Gate gagal tanpa override

- **WHEN** foto check-in dinyatakan gagal dan petugas tidak melakukan override
- **THEN** kiosk tidak mengirim status ke CRM dan kembali ke layar Check In

### Requirement: Pesan sukses sesuai aksi

Layar sukses SHALL menampilkan `CheckIn Success. Please continue to your destination.` untuk check-in dan `CheckOut Success. Thank you.` untuk check-out.

#### Scenario: Sukses check-in

- **WHEN** pengiriman status `in` berhasil
- **THEN** layar sukses menampilkan pesan check-in

#### Scenario: Sukses check-out

- **WHEN** pengiriman status `out` berhasil
- **THEN** layar sukses menampilkan pesan check-out

### Requirement: Kegagalan menampilkan layar error

Kiosk SHALL menampilkan layar error dengan pesan yang dapat dibaca ketika verifikasi CRM, capture, atau pengiriman status gagal, dan MUST NOT menampilkan layar sukses.

#### Scenario: Verifikasi CRM gagal

- **WHEN** permintaan detail pengunjung gagal
- **THEN** kiosk menampilkan layar error dengan pesan kegagalan koneksi atau server

#### Scenario: Capture gagal

- **WHEN** kamera atau detektor wajah gagal saat capture
- **THEN** kiosk menampilkan layar error dan tidak mengirim status ke CRM

#### Scenario: Pengiriman status gagal

- **WHEN** permintaan perubahan status ke CRM gagal
- **THEN** kiosk menampilkan layar error dan tidak menampilkan layar sukses

### Requirement: Kembali otomatis ke idle

Setelah layar sukses, ditolak, atau error, kiosk SHALL kembali ke idle setelah `idle_timeout_ms`; pemindaian baru SHALL membatalkan timer kembali otomatis.

#### Scenario: Tidak ada interaksi setelah layar akhir

- **WHEN** layar sukses, ditolak, atau error tampil dan tidak ada interaksi sampai `idle_timeout_ms` berlalu
- **THEN** kiosk kembali ke layar idle dan membersihkan sesi sebelumnya

#### Scenario: Pemindaian baru sebelum timeout

- **WHEN** kode baru dipindai sebelum timer kembali otomatis habis
- **THEN** kiosk membatalkan timer lama dan memproses kode baru

### Requirement: Reset membersihkan sesi

Reset ke idle SHALL menghapus data pengunjung, hasil gate, foto tertunda, pesan error, dan status override.

#### Scenario: Reset setelah verifikasi

- **WHEN** kiosk kembali ke idle
- **THEN** data pengunjung, hasil gate, foto tertunda, pesan error, dan status override tidak lagi tersedia

### Requirement: Hasil scan lama tidak menimpa scan terbaru

Jika kode baru dipindai sebelum verifikasi sebelumnya selesai, kiosk SHALL membatalkan permintaan lama dan hanya hasil kode terbaru yang boleh mengubah tampilan.

#### Scenario: Respons lama datang setelah scan baru

- **WHEN** respons untuk kode lama tiba setelah kode baru mulai diproses
- **THEN** respons lama diabaikan dan tampilan tetap mengikuti hasil kode terbaru
