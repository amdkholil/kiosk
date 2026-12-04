# Spec Delta

## MODIFIED Requirements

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

Kiosk SHALL menginisialisasi kamera saat startup memakai `camera_index`; di Windows dan Linux `camera_width` dan `camera_height` menjadi target mode kamera UVC; jika kamera tidak tersedia atau gagal dibuka, preview SHALL kosong dan status kamera tidak siap tanpa menghentikan aplikasi.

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

## ADDED Requirements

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
