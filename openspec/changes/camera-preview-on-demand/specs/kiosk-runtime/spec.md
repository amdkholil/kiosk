# Spec Delta

## ADDED Requirements

### Requirement: Stream preview kamera on-demand

Kiosk SHALL membuka device kamera sekali saat startup lalu menghentikan stream
preview setelah pemilihan mode berhasil; device USB SHALL tetap terbuka.
Stream preview SHALL hanya dinyalakan saat layar check-in membutuhkan kamera
(`checkinReady`, `capturing`, `validating`) atau saat modal Preview Kamera di
halaman setting terbuka, dan SHALL dihentikan saat kembali ke idle, checkout,
atau setelah modal ditutup tanpa menutup device USB.

#### Scenario: Idle setelah startup

- **WHEN** kiosk selesai inisialisasi kamera dan berada di layar idle
- **THEN** device kamera tetap terbuka tetapi stream preview tidak berjalan

#### Scenario: Masuk layar check-in

- **WHEN** pengunjung terverifikasi dapat check-in dan layar verifikasi check-in tampil
- **THEN** stream preview kamera diaktifkan dan preview/overlay wajah berjalan

#### Scenario: Meninggalkan alur check-in

- **WHEN** kiosk kembali ke idle, pindah ke checkout, atau selesai check-in
- **THEN** stream preview dihentikan tanpa menutup device USB

#### Scenario: Aktifkan ulang setelah stream dihentikan

- **WHEN** stream preview dihentikan lalu dibutuhkan lagi untuk check-in atau modal preview
- **THEN** stream preview dapat dinyalakan kembali pada device yang sama tanpa membuka ulang USB

### Requirement: Pengamanan capture saat preview belum aktif

Kiosk SHALL memastikan stream preview sudah aktif sebelum mengizinkan aksi
Check In/capture; jika aktivasi stream gagal, kiosk SHALL menampilkan pesan
error kamera dan menyediakan retry tanpa menutup/membuka ulang device yang
sudah terbuka. `FaceMonitor` SHALL dihentikan sebelum stream preview
dihentikan.

#### Scenario: Preview belum siap

- **WHEN** layar check-in tampil tetapi stream preview belum selesai diaktifkan
- **THEN** aksi Check In belum dapat memicu capture sampai kamera siap

#### Scenario: Gagal mengaktifkan stream

- **WHEN** aktivasi stream preview gagal pada device yang sudah terbuka
- **THEN** kiosk menampilkan pesan error kamera dan retry mencoba mengaktifkan stream lagi tanpa membuka ulang USB

#### Scenario: Menonaktifkan stream saat monitor berjalan

- **WHEN** stream preview akan dihentikan saat FaceMonitor sedang aktif
- **THEN** FaceMonitor dihentikan terlebih dahulu
