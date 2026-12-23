# kiosk-runtime Specification

## Purpose

Mendefinisikan runtime kiosk: pemilihan kamera dan detektor, capture, tampilan kanvas 768x1366, media dan audio, fullscreen, serta penutupan aplikasi.

## Requirements

### Requirement: Pemilihan layanan kamera dan detektor

Di Windows dan Linux kiosk SHALL memakai kamera asli dan detektor wajah TFLite; di platform lain, atau saat `KIOSK_DEMO=true`, kiosk SHALL memakai kamera dan detektor demo.

#### Scenario: Berjalan di Windows

- **WHEN** aplikasi dijalankan di Windows tanpa `KIOSK_DEMO`
- **THEN** kiosk memakai kamera perangkat dan detektor wajah TFLite

#### Scenario: Berjalan di Linux

- **WHEN** aplikasi dijalankan di Linux tanpa `KIOSK_DEMO`
- **THEN** kiosk memakai kamera UVC yang terpasang dan detektor wajah TFLite

#### Scenario: Platform lain

- **WHEN** aplikasi dijalankan di platform selain Windows dan Linux
- **THEN** kiosk memakai kamera dan detektor demo

#### Scenario: Mode demo dipaksa

- **WHEN** aplikasi dijalankan dengan `KIOSK_DEMO=true`
- **THEN** kiosk memakai layanan kamera dan detektor demo di platform mana pun

### Requirement: Inisialisasi kamera

Kiosk SHALL init kamera saat startup memakai `camera_index` dan target `camera_width` x `camera_height`. Jika gagal, preview kosong tanpa hentikan app. Kiosk SHALL retry otomatis dan sediakan aksi `Coba lagi`. Pesan SHALL bedakan tidak ditemukan, izin ditolak, dan sibuk.

#### Scenario: Kamera tidak ditemukan

- **WHEN** tidak ada kamera yang terdeteksi
- **THEN** kiosk tetap berjalan, preview kamera kosong, dan status kamera tidak siap

#### Scenario: Indeks kamera di luar jangkauan

- **WHEN** `camera_index` lebih besar dari jumlah kamera yang tersedia
- **THEN** kiosk memakai kamera terakhir yang tersedia

#### Scenario: Preset resolusi

- **WHEN** aplikasi berjalan di Windows dan `camera_width` bernilai 640, 1280, atau lebih besar dari 1280
- **THEN** kiosk memilih mode UVC yang paling mendekati resolusi tersebut

#### Scenario: Pemilihan mode kamera

- **WHEN** aplikasi berjalan di Windows atau Linux dan kamera menyediakan beberapa mode
- **THEN** kiosk memilih mode yang paling mendekati `camera_width` x `camera_height`

#### Scenario: Kamera Linux gagal dibuka

- **WHEN** perangkat kamera Linux tidak dapat dibuka karena izin atau gangguan perangkat
- **THEN** kiosk tetap berjalan, preview kosong, dan pesan kesalahan kamera tersedia untuk layar error

#### Scenario: Kamera dipasang setelah gagal

- **WHEN** kamera dipasang setelah startup gagal tanpa restart
- **THEN** retry otomatis berhasil dan preview tampil tanpa restart

#### Scenario: Izin ditolak

- **WHEN** akses USB ditolak karena udev atau permission
- **THEN** layar menampilkan pesan izin dan arahan udev serta tetap menerima scan

#### Scenario: Retry manual

- **WHEN** pengguna menekan `Coba lagi` saat kamera tidak siap
- **THEN** kiosk memulai ulang inisialisasi tanpa restart aplikasi

#### Scenario: Kamera sibuk

- **WHEN** kamera dipakai aplikasi lain
- **THEN** pesan menyebutkan kamera sibuk dan retry tetap dijadwalkan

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

Layar idle SHALL menampilkan header logo AREA31, kartu video sambutan dengan overlay judul dan subjudul, penanda slide sesuai jumlah media, kartu ajakan scan QR dengan panah menuju area scan, langkah alur, petunjuk lokasi scanner fisik, dan footer bantuan pada kanvas 768x1366.

#### Scenario: Idle ditampilkan

- **WHEN** kiosk berada di fase idle
- **THEN** layar menampilkan header logo, kartu video, kartu scan QR, langkah alur, petunjuk lokasi scanner, dan footer

#### Scenario: Jumlah media berubah

- **WHEN** konfigurasi memuat dua media sambutan
- **THEN** kartu video menampilkan dua penanda slide dan memutar media secara berurutan

### Requirement: Layar verifikasi pengunjung

Layar verifikasi SHALL menampilkan header, preview kamera dengan panduan oval wajah, kartu detail pengunjung berisi nama, perusahaan, status, nomor kunjungan, tujuan, dan lokasi, serta satu tombol aksi utama berlabel `Check In` atau `Check Out` dengan gaya amber.

#### Scenario: Check In tersedia

- **WHEN** pengunjung berstatus `waiting` dan tervalidasi
- **THEN** layar menampilkan data pengunjung dan tombol utama `Check In` bergaya amber terisi

#### Scenario: Check Out tersedia

- **WHEN** pengunjung berstatus `in` dan tervalidasi
- **THEN** layar menampilkan data pengunjung dan tombol utama `Check Out` bergaya outline amber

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

Status sukses, ditolak, dan error SHALL tampil sebagai modal overlay di atas layar dasar yang diredupkan; modal sukses menampilkan nama dan waktu, modal ditolak menampilkan alasan dengan aksen merah tanpa teks berkedip, dan modal error menampilkan pesan kegagalan yang dapat ditindaklanjuti.

#### Scenario: Check-in sukses

- **WHEN** status `in` berhasil dikirim
- **THEN** modal sukses tampil di atas layar verifikasi dengan nama pengunjung dan waktu check-in

#### Scenario: Akses ditolak

- **WHEN** pengunjung tidak berhak check-in atau check-out
- **THEN** modal ditolak tampil dengan alasan penolakan dan arahan menghubungi petugas

#### Scenario: Error koneksi

- **WHEN** koneksi CRM gagal
- **THEN** modal error tampil dengan pesan kegagalan dan penyebab yang sesuai

### Requirement: Media sambutan dan audio prompt

Media sambutan SHALL diputar dari daftar `welcome_media` secara berurutan sesuai `duration_ms` item config, tanpa suara, berulang, dan dijeda di luar fase idle. Item carousel API tanpa durasi memakai 12 detik. Sumber aset, file, dan HTTP SHALL didukung; kegagalan satu media MUST digantikan poster atau dilewati tanpa menghentikan alur kiosk, dan audio prompt tetap diputar untuk sukses, ditolak, error, dan percobaan ulang.

#### Scenario: Kembali ke idle

- **WHEN** kiosk kembali ke layar idle
- **THEN** pemutaran media sambutan dilanjutkan dari slide terakhir yang aktif

#### Scenario: Meninggalkan idle

- **WHEN** kiosk berpindah dari idle ke layar lain
- **THEN** media sambutan dijeda

#### Scenario: Slide berikutnya

- **WHEN** durasi slide aktif telah tercapai
- **THEN** kiosk beralih ke slide berikutnya dan kembali ke slide pertama setelah slide terakhir

#### Scenario: Media gagal dimuat

- **WHEN** satu slide gagal dimuat atau diputar
- **THEN** kiosk menampilkan poster slide tersebut, melanjutkan ke slide berikutnya setelah jeda singkat, dan tidak menghentikan alur kiosk

#### Scenario: Semua media gagal

- **WHEN** seluruh slide gagal dimuat
- **THEN** layar idle menampilkan latar statis dan kiosk tetap menerima input scan

#### Scenario: Sukses check-out

- **WHEN** check-out berhasil
- **THEN** kiosk memutar audio prompt check-out

#### Scenario: Error karena deteksi wajah

- **WHEN** pesan error berkaitan dengan model atau deteksi wajah
- **THEN** kiosk memutar audio `noface.mp3`, selain itu audio `connection_failed.mp3`

#### Scenario: Durasi config

- **WHEN** item config memuat `duration_ms` 8000
- **THEN** image tampil 8 detik sesuai config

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

### Requirement: Redaksi log

Log terstruktur SHALL meredaksi nilai untuk kunci yang mengandung `password`, `username`, `authorization`, `token`, `secret`, `photo`, `credential`, `apikey`, atau `api_key`, serta string yang lebih panjang dari 256 karakter. Lapisan CRM MUST NOT mencatat body respons mentah; cukup catat URL, status code, dan kind error.

#### Scenario: Log memuat kredensial

- **WHEN** log menulis field `password` atau `authorization`
- **THEN** nilainya diganti dengan penanda redaksi

#### Scenario: Log memuat foto

- **WHEN** log menulis field yang mengandung `photo`
- **THEN** nilainya diganti dengan penanda redaksi

#### Scenario: CRM mencatat tanpa body

- **WHEN** GET/PUT CRM selesai atau gagal
- **THEN** log hanya berisi URL, status, dan kind tanpa body respons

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

### Requirement: Check-out tanpa capture otomatis

Setelah Check Out, kiosk SHALL langsung mengirim status ke CRM tanpa mengambil foto, tanpa mengonversi frame, dan tanpa menjalankan deteksi atau validasi wajah.

#### Scenario: Check-out berhasil

- **WHEN** pengunjung menekan Check Out
- **THEN** kiosk langsung mengirim status `out` dan tidak memicu capture kamera

#### Scenario: Kamera tidak tersedia saat check-out

- **WHEN** kamera gagal atau belum siap dan pengunjung menekan Check Out
- **THEN** kiosk tetap mengirim status `out` karena check-out tidak membutuhkan foto

#### Scenario: Live face overlay tidak aktif saat Check Out

- **WHEN** layar Check Out ditampilkan
- **THEN** kiosk tidak menampilkan badge wajah live atau bounding box live

#### Scenario: Alur capture hanya untuk Check In

- **WHEN** kiosk berada di fase capture
- **THEN** alur capture tersebut hanya berasal dari Check In dan tidak dipakai untuk Check Out

### Requirement: Pemilihan mode kamera Linux

Di Linux kiosk SHALL memilih mode kamera yang paling mendekati `camera_width` x `camera_height`, mengutamakan mode MJPEG bila tersedia, dan SHALL mencoba mode alternatif bila mode pertama gagal menghasilkan frame.

#### Scenario: Target resolusi tersedia

- **WHEN** kamera menyediakan mode yang mendekati resolusi target
- **THEN** kiosk memakai mode tersebut untuk preview dan capture

#### Scenario: Mode pertama gagal

- **WHEN** mode kamera pertama gagal dimulai atau tidak menghasilkan frame valid
- **THEN** kiosk mencoba mode berikutnya yang tersedia sampai berhasil atau seluruh kandidat habis

#### Scenario: Tidak ada mode yang berhasil

- **WHEN** seluruh mode kamera gagal dimulai
- **THEN** kiosk menandai kamera tidak siap dan menampilkan pesan kesalahan

### Requirement: Preview dan capture kamera Linux

Di Linux kiosk SHALL menampilkan preview kamera melalui texture dan SHALL mengambil satu foto JPEG saat capture; foto yang sama SHALL dikonversi ke grayscale untuk evaluasi gate wajah.

#### Scenario: Preview kamera tampil

- **WHEN** kamera Linux berhasil diinisialisasi
- **THEN** layar verifikasi menampilkan preview langsung dari kamera

#### Scenario: Capture check-in

- **WHEN** fase capture check-in dimulai
- **THEN** kiosk mengambil satu JPEG dari kamera dan mengonversinya menjadi citra grayscale untuk deteksi wajah

#### Scenario: Capture tanpa preview aktif

- **WHEN** capture diminta tetapi preview kamera belum aktif
- **THEN** kiosk melaporkan kegagalan capture dan tidak mengirim status ke CRM

### Requirement: Runtime TFLite Linux

Build Linux SHALL menyertakan `libtensorflowlite_c-linux.so` di bundle `blobs/`; detektor SHALL memuat model dari `face_detector_model_path` dan SHALL menampilkan pesan kesalahan yang jelas bila library atau model gagal dimuat.

#### Scenario: Library dan model tersedia

- **WHEN** aplikasi Linux dijalankan dan library serta model tersedia
- **THEN** detektor menjalankan inferensi TFLite untuk setiap capture

#### Scenario: Library TFLite hilang

- **WHEN** `libtensorflowlite_c-linux.so` tidak ada di bundle
- **THEN** kiosk menampilkan pesan bahwa deteksi wajah tidak tersedia dan tidak mengirim status ke CRM

#### Scenario: Model gagal dimuat

- **WHEN** file model tidak ditemukan atau tidak dapat dibaca
- **THEN** kiosk menampilkan pesan kegagalan model dan tidak melanjutkan check-in

### Requirement: Izin akses kamera Linux

Kiosk SHALL memerlukan izin baca-tulis ke device USB kamera; bila izin ditolak, kiosk SHALL menampilkan pesan error kamera dan tetap berjalan tanpa crash.

#### Scenario: Izin USB ditolak

- **WHEN** user kiosk tidak memiliki izin ke device USB kamera
- **THEN** kiosk menampilkan pesan error kamera dan tetap berada di layar idle

#### Scenario: Izin USB tersedia

- **WHEN** user kiosk memiliki izin ke device USB kamera
- **THEN** kiosk dapat membuka kamera dan memulai preview

### Requirement: Mirroring preview kamera dapat diatur

Jika `camera_mirror` bernilai `true`, kiosk SHALL menampilkan preview kamera
dan frame analisis live dalam kondisi mirror horizontal; jika `false`,
keduanya tampil tanpa mirror. Overlay wajah SHALL tetap sejajar dengan preview.

#### Scenario: Mirroring aktif

- **WHEN** `camera_mirror` bernilai `true` dan kamera aktif
- **THEN** preview dan frame analisis live tampil mirror horizontal dengan overlay wajah sejajar

#### Scenario: Mirroring nonaktif

- **WHEN** `camera_mirror` bernilai `false` dan kamera aktif
- **THEN** preview dan frame analisis live tampil tanpa mirror

### Requirement: Foto capture tidak ikut mirror

Foto check-in yang dikirim ke CRM MUST NOT ikut di-mirror oleh `camera_mirror`;
rotasi dan orientasi vertikal kamera tetap dipertahankan.

#### Scenario: Capture saat mirroring aktif

- **WHEN** `camera_mirror` bernilai `true` dan pengunjung menekan Check In
- **THEN** foto yang dikirim ke CRM berorientasi asli tanpa mirror horizontal
