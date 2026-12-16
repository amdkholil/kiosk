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

Check Out SHALL langsung mengirim status `out` tanpa mengambil foto baru dan tanpa menjalankan gate visibilitas wajah, dengan `photo_data` kosong, `checkin_at` lama, dan `checkout_at` waktu UTC saat ini. Setelah berhasil, kiosk SHALL menampilkan layar sukses check-out lalu kembali ke idle.

#### Scenario: Check Out berhasil

- **WHEN** pengunjung yang berstatus `in` menekan tombol Check Out
- **THEN** kiosk mengirim status `out` tanpa foto, dengan `checkin_at` lama dan `checkout_at` baru

#### Scenario: Check Out tidak memicu capture

- **WHEN** pengunjung menekan tombol Check Out
- **THEN** kiosk tidak menampilkan capture foto dan tidak menjalankan validasi wajah

#### Scenario: Layar check-out tanpa preview kamera

- **WHEN** kiosk menampilkan layar verifikasi untuk Check Out
- **THEN** panel preview kamera disembunyikan, kartu pengunjung digeser ke atas, dan teks tidak mengklaim ada pengambilan foto

#### Scenario: Check Out gagal

- **WHEN** pengiriman status `out` gagal
- **THEN** kiosk menampilkan error dan tidak mengulang capture foto

#### Scenario: Tidak ada retry atau override checkout

- **WHEN** pengunjung menekan Check Out
- **THEN** kiosk tidak menampilkan alur retry foto, override gate wajah, atau validasi masker

#### Scenario: Check-in tetap memakai foto dan gate

- **WHEN** pengunjung menekan Check In
- **THEN** kiosk tetap mengambil foto, menjalankan deteksi wajah dan masker, lalu memakai gate sebagai keputusan akhir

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

Setelah layar sukses, ditolak, atau error, kiosk SHALL kembali ke idle setelah `idle_timeout_ms`; pemindaian baru SHALL membatalkan timer kembali otomatis. Dari layar verify (`checkinReady/checkoutReady`) tanpa aksi selama 60 detik, kiosk SHALL kembali ke idle dan membersihkan sesi (privasi).

#### Scenario: Tidak ada interaksi setelah layar akhir

- **WHEN** layar sukses, ditolak, atau error tampil dan tidak ada interaksi sampai `idle_timeout_ms` berlalu
- **THEN** kiosk kembali ke layar idle dan membersihkan sesi sebelumnya

#### Scenario: Pemindaian baru sebelum timeout

- **WHEN** kode baru dipindai sebelum timer kembali otomatis habis
- **THEN** kiosk membatalkan timer lama dan memproses kode baru

#### Scenario: Verify ditinggalkan

- **WHEN** layar verify tampil 60 detik tanpa aksi, scan baru, atau cancel
- **THEN** kiosk kembali ke idle dan menghapus data pengunjung

#### Scenario: Aksi membatalkan timer verify

- **WHEN** pengunjung menekan Check In, Check Out, Cancel, atau memindai kode baru sebelum 60 detik
- **THEN** timer verify dibatalkan dan alur lanjut normal

### Requirement: Reset membersihkan sesi

Reset ke idle SHALL menghapus data pengunjung, hasil gate, foto tertunda, pesan error, dan status override.

#### Scenario: Reset setelah verifikasi

- **WHEN** kiosk kembali ke idle
- **THEN** data pengunjung, hasil gate, foto tertunda, pesan error, dan status override tidak lagi tersedia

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
