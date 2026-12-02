# kiosk-runtime Specification

## Purpose

Mendefinisikan runtime kiosk: pemilihan kamera dan detektor, capture, tampilan kanvas 768x1366, media dan audio, fullscreen, serta penutupan aplikasi.

## Requirements

### Requirement: Pemilihan layanan kamera dan detektor

Di Windows kiosk SHALL memakai kamera asli dan detektor TFLite; di platform lain atau saat `KIOSK_DEMO=true`, kiosk SHALL memakai kamera dan detektor demo.

#### Scenario: Berjalan di Windows

- **WHEN** aplikasi dijalankan di Windows tanpa `KIOSK_DEMO`
- **THEN** kiosk memakai kamera perangkat dan detektor wajah TFLite

#### Scenario: Berjalan di Linux

- **WHEN** aplikasi dijalankan di Linux
- **THEN** kiosk memakai kamera demo yang menghasilkan JPEG sintetis dan detektor demo yang selalu mengembalikan wajah valid

#### Scenario: Mode demo dipaksa

- **WHEN** aplikasi dijalankan di Windows dengan `KIOSK_DEMO=true`
- **THEN** kiosk memakai layanan kamera dan detektor demo

### Requirement: Inisialisasi kamera

Kiosk SHALL menginisialisasi kamera saat startup memakai `camera_index` dan preset resolusi berdasarkan `camera_width`; jika kamera tidak tersedia, preview SHALL kosong dan status kamera tidak siap tanpa menghentikan aplikasi.

#### Scenario: Kamera tidak ditemukan

- **WHEN** tidak ada kamera yang terdeteksi
- **THEN** kiosk tetap berjalan, preview kamera kosong, dan status kamera tidak siap

#### Scenario: Indeks kamera di luar jangkauan

- **WHEN** `camera_index` lebih besar dari jumlah kamera yang tersedia
- **THEN** kiosk memakai kamera terakhir yang tersedia

#### Scenario: Preset resolusi

- **WHEN** `camera_width` bernilai 640, 1280, atau lebih besar dari 1280
- **THEN** kiosk meminta preset resolusi medium, high, atau very high secara berurutan

### Requirement: Capture otomatis saat check-in

Setelah Check In, kiosk SHALL mengambil tepat satu foto JPEG setelah sekitar 350 ms, mengonversinya ke grayscale, menjalankan deteksi wajah, lalu menyerahkan hasilnya ke validasi; tidak ada tombol ambil foto terpisah.

#### Scenario: Capture berhasil

- **WHEN** fase pengambilan foto dimulai
- **THEN** kiosk mengambil satu foto, mengonversinya ke grayscale, mendeteksi wajah, dan masuk ke validasi

#### Scenario: Capture tidak diulang otomatis

- **WHEN** pengunjung tidak menekan Check In lagi
- **THEN** kiosk tidak mengambil foto tambahan setelah capture pertama

### Requirement: Kegagalan capture atau deteksi

Jika capture atau deteksi wajah gagal, kiosk SHALL menampilkan layar error dengan pesan kegagalan dan MUST NOT mengirim status ke CRM.

#### Scenario: Kamera belum siap

- **WHEN** capture diminta tetapi kamera belum siap
- **THEN** kiosk menampilkan layar error dan tidak mengirim status

#### Scenario: Detektor tidak tersedia

- **WHEN** detektor wajah gagal dijalankan
- **THEN** kiosk menampilkan pesan bahwa deteksi wajah tidak tersedia dan tidak mengirim status

### Requirement: Kanvas tetap dan area close

Semua layar SHALL memakai kanvas logis 768x1366 yang diskalakan dengan `contain` ke layar fisik; area close transparan berukuran 71x91 di posisi (10,1250) SHALL menutup aplikasi saat ditekan.

#### Scenario: Layar fisik berbeda ukuran

- **WHEN** aplikasi tampil di layar yang lebih kecil atau lebih lebar dari 768x1366
- **THEN** kanvas diskalakan tanpa mengubah proporsi dan tanpa terpotong

#### Scenario: Area close ditekan

- **WHEN** pengguna menekan area close di kiri bawah
- **THEN** aplikasi keluar

### Requirement: Layar idle

Layar idle SHALL menampilkan logo, video sambutan, teks `Please Scan your QRCODE`, gambar QR, dan gambar guide pada posisi kanvas yang ditetapkan.

#### Scenario: Idle ditampilkan

- **WHEN** kiosk berada di fase idle
- **THEN** layar menampilkan logo, video, ajakan scan, QR, dan guide

### Requirement: Layar verifikasi pengunjung

Layar verifikasi SHALL menampilkan preview kamera, nama, perusahaan, status, deskripsi kunjungan, dan tombol Check In atau Check Out; tombol Check In berwarna biru dan tombol Check Out berwarna merah dengan radius 35.

#### Scenario: Check In tersedia

- **WHEN** pengunjung berstatus `waiting` dan tervalidasi
- **THEN** layar menampilkan data pengunjung dan tombol Check In biru dengan ikon

#### Scenario: Check Out tersedia

- **WHEN** pengunjung berstatus `in` dan tervalidasi
- **THEN** layar menampilkan data pengunjung dan tombol Check Out merah dengan ikon

### Requirement: Overlay validasi

Validasi foto SHALL tampil sebagai overlay di frame verifikasi, bukan layar terpisah; peringatan SHALL menyediakan tombol override, dan overlay SHALL selalu menyediakan tombol coba lagi.

#### Scenario: Validasi lulus

- **WHEN** gate memutuskan lulus
- **THEN** kiosk melanjutkan ke pengiriman tanpa menampilkan overlay peringatan

#### Scenario: Validasi memberi peringatan

- **WHEN** gate memutuskan peringatan
- **THEN** overlay menampilkan umpan balik, tombol override, dan tombol coba lagi

#### Scenario: Validasi gagal

- **WHEN** gate memutuskan gagal
- **THEN** kiosk kembali ke layar Check In tanpa mengirim status

### Requirement: Layar hasil

Layar sukses SHALL menampilkan pesan sukses, preview kamera, nama, perusahaan, status, dan deskripsi; layar ditolak SHALL menampilkan teks berkedip setiap 500 ms dan ikon denied; layar error SHALL menampilkan pesan merah dan ikon no_wifi.

#### Scenario: Check-in sukses

- **WHEN** status `in` berhasil dikirim
- **THEN** layar sukses menampilkan pesan check-in dan data pengunjung

#### Scenario: Akses ditolak

- **WHEN** pengunjung tidak berhak check-in atau check-out
- **THEN** layar ditolak menampilkan teks berkedip dan ikon denied

#### Scenario: Error koneksi

- **WHEN** koneksi CRM gagal
- **THEN** layar error menampilkan pesan merah dan ikon no_wifi

### Requirement: Media sambutan dan audio prompt

Video sambutan SHALL diputar berulang tanpa suara di layar idle dan dijeda di luar idle; audio prompt SHALL diputar untuk sukses check-in, sukses check-out, akses ditolak, error, dan percobaan ulang; kegagalan media MUST NOT menghentikan alur kiosk.

#### Scenario: Kembali ke idle

- **WHEN** kiosk kembali ke layar idle
- **THEN** video sambutan diputar berulang tanpa suara

#### Scenario: Meninggalkan idle

- **WHEN** kiosk berpindah dari idle ke layar lain
- **THEN** video sambutan dijeda

#### Scenario: Sukses check-out

- **WHEN** check-out berhasil
- **THEN** kiosk memutar audio prompt check-out

#### Scenario: Error karena deteksi wajah

- **WHEN** pesan error berkaitan dengan model atau deteksi wajah
- **THEN** kiosk memutar audio `noface.mp3`, selain itu audio `connection_failed.mp3`

#### Scenario: Media gagal dimuat

- **WHEN** video atau audio gagal diputar
- **THEN** kiosk tetap melanjutkan alur tanpa menampilkan error media

### Requirement: Mode jendela

Jika `fullscreen=true`, jendela SHALL fullscreen, selalu di atas, dan tanpa title bar; jika `false`, jendela SHALL berukuran 768x1366 dan terpusat; kegagalan window manager MUST NOT mencegah aplikasi berjalan.

#### Scenario: Mode produksi

- **WHEN** `fullscreen=true`
- **THEN** kiosk tampil fullscreen, selalu di atas, dan tanpa title bar

#### Scenario: Mode jendela untuk demo

- **WHEN** `fullscreen=false`
- **THEN** kiosk tampil sebagai jendela 768x1366 yang terpusat

#### Scenario: Window manager tidak tersedia

- **WHEN** pengaturan jendela gagal
- **THEN** aplikasi tetap dijalankan

### Requirement: Redaksi log

Log terstruktur SHALL meredaksi nilai untuk kunci yang mengandung `password`, `username`, `authorization`, `token`, `secret`, `photo`, `credential`, `apikey`, atau `api_key`, serta string yang lebih panjang dari 256 karakter.

#### Scenario: Log memuat kredensial

- **WHEN** log menulis field `password` atau `authorization`
- **THEN** nilainya diganti dengan penanda redaksi

#### Scenario: Log memuat foto

- **WHEN** log menulis field yang mengandung `photo`
- **THEN** nilainya diganti dengan penanda redaksi

### Requirement: Icon window Linux

Di Linux, setelah window siap, kiosk SHALL memuat `assets/icon.png` sebagai icon window dan taskbar; kegagalan pemuatan icon MUST NOT menghentikan startup atau mengubah alur kiosk.

#### Scenario: Linux memuat icon aplikasi

- **WHEN** aplikasi dijalankan di Linux dan window sudah siap
- **THEN** kiosk memuat `assets/icon.png` dan menampilkannya sebagai icon window/taskbar

#### Scenario: Icon gagal dimuat

- **WHEN** file icon tidak dapat dibaca atau tidak didukung window manager
- **THEN** aplikasi tetap berjalan dan alur kiosk tidak terpengaruh

#### Scenario: Windows tidak berubah

- **WHEN** aplikasi dijalankan di Windows
- **THEN** kiosk tidak memakai jalur icon Linux dan tetap memakai icon executable yang sudah ada

### Requirement: Asset icon Linux dibundel

Build Linux SHALL menyertakan `assets/icon.png` di `data/flutter_assets/assets/icon.png` agar icon dapat dimuat relatif terhadap executable.

#### Scenario: Asset tersedia setelah build

- **WHEN** aplikasi Linux dibangun atau dijalankan
- **THEN** `assets/icon.png` tersedia di bundle `data/flutter_assets/assets/icon.png`

#### Scenario: Asset tidak terdaftar

- **WHEN** `assets/icon.png` tidak dideklarasikan sebagai asset Flutter
- **THEN** file tidak tersedia di bundle dan requirement ini tidak terpenuhi
