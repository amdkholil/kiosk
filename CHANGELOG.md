# Changelog

Semua perubahan penting pada AREA31 Kiosk. Format mengikuti
[Keep a Changelog](https://keepachangelog.com/) dan versi mengikuti SemVer.

## [2.9.2] - 2026-12-23

### Fixed

- Field `checkin_at` dan `checkout_at` yang dikirim ke CRM kembali memakai
  format versi lama (kiosk Python): waktu lokal tanpa zona dipisah spasi,
  `yyyy-MM-dd HH:mm:ss[.ffffff]`, sehingga server menerima format yang sama
  persis seperti sebelumnya dan laporan kunjungan tidak bergeser.

## [2.9.1] - 2026-12-23

### Added

- Setting `camera_mirror` (default `false`) dan switch **Mirror camera
  preview** di halaman konfigurasi untuk mencerminkan preview kamera; foto
  check-in ke CRM tetap memakai orientasi asli.
- Tombol **Preview Kamera** di kartu **Kamera** yang membuka modal preview
  on-demand (rasio 4:3) dengan status siap/error, tombol **Coba Lagi**, dan
  **Tutup**.
- Setting kamera (`camera_index`, `camera_width`, `camera_height`,
  `camera_mirror`) dipindahkan ke kartu **Kamera** tersendiri di halaman
  konfigurasi, dengan catatan perubahan berlaku setelah Simpan + Restart.

### Changed

- Lifecycle kamera memakai Opsi B: device USB tetap terbuka, tetapi stream
  preview hanya dinyalakan saat layar check-in membutuhkan kamera atau modal
  **Preview Kamera** dibuka, dan dihentikan saat idle, checkout, selesai, atau
  halaman konfigurasi tanpa modal.
- Tombol **Check In** tampil nonaktif sampai preview kamera siap; tombol
  **Cancel** tetap tersedia.
- Dokumentasi konfigurasi dan contoh JSON diperbarui untuk `camera_mirror`,
  `tls_skip_verify`, dan preview kamera.

### Fixed

- Perbaikan audit runtime: penyimpanan config diserialisasi dan atomik dengan
  pemulihan backup, hasil scan lama diabaikan setelah sesi baru, lifecycle
  `FaceMonitor` dan guard generasi diperbaiki, serta race buka/tutup media dan
  dispose kamera diserialisasi.
- Klien HTTP carousel, updater, dan tes koneksi kini ditutup dengan benar;
  timeout tambahan ditambahkan pada updater dan unduhan checksum.
- Retry pemuatan model wajah, guard dispose classifier/isolate, batas ukuran
  file log harian (10 MB) dan daftar memori, serta pembersihan kode mati.

## [2.9.0] - 2026-12-22

### Added

- Root CA publik `SSL.com TLS RSA Root CA 2022` dibundel ke trust store
  aplikasi, sehingga koneksi HTTPS CRM di Windows tidak gagal
  `CERTIFICATE_VERIFY_FAILED: unable to get local issuer certificate`.
- Setting `tls_skip_verify` (default `false`) beserta switch **Skip TLS
  certificate check (unsafe)** di halaman konfigurasi untuk bypass verifikasi
  sertifikat TLS (darurat).
- Tombol **Tes Koneksi** di samping **Buka File Log** untuk menguji koneksi dan
  login Basic Auth memakai isian form; hasil tes tercatat di file log.
- Validasi per field di halaman konfigurasi (URL CRM, pasangan username/
  password, angka kamera/scanner/timeout) dengan pesan error inline.

### Changed

- Halaman konfigurasi dirapikan: section **Koneksi & Diagnostik** terpisah dari
  Basic, jarak antar kartu 24px, peringatan pada switch TLS, tooltip pada ikon
  password, dan pengumuman hasil/error via live region.
- Kontras tema terang diperbaiki (teks aksen, border kontrol, tombol outlined)
  dan kontras tombol amber di tema gelap.

## [2.8.1] - 2026-12-22

### Fixed

- Log kegagalan transport kini menyertakan penyebab asli (`cause`) dan
  memetakan error TLS/`HandshakeException` ke `bad_certificate`, sehingga
  kegagalan HTTPS di Windows tidak lagi hanya tercatat sebagai `unknown`.

## [2.8.0] - 2026-12-22

### Added

- Log file harian persisten `kiosk-YYYY-MM-DD.log` di
  `%LOCALAPPDATA%\AREA31 Kiosk\logs\` (Windows) atau
  `~/.local/share/AREA31 Kiosk/logs/` (Linux), dengan retensi otomatis 7 hari
  saat startup dan pergantian tanggal.
- Pencatatan error runtime tak tertangkap dan kegagalan transport CRM
  (URL, tipe error, durasi, status code) ke file log, dengan redaksi data
  sensitif, pemotongan baris panjang, dan sifat fail-safe.
- Tombol **Buka File Log** di halaman konfigurasi untuk membuka file log
  harian terbaru (atau folder log bila belum ada file) dengan aplikasi default
  OS.

## [2.7.0] - 2026-12-16

### Added

- Setting **Show face landmark labels** (`face_landmark_labels`, default
  mati): menggambar titik beserta label teks (mata kiri/kanan, hidung, mulut)
  di overlay kamera untuk teknisi.
- Setting **Show live face overlay** (`face_overlay_enabled`, default mati):
  menampilkan kotak wajah di overlay; badge status wajah tetap live apa pun
  nilai setting.

### Changed

- Layar check-out tidak lagi menampilkan panel preview kamera; kartu
  pengunjung digeser ke atas dan teks menyatakan tidak ada foto yang diambil.

## [2.6.0] - 2026-12-15

### Added

- Mode terang (light mode) untuk seluruh chrome aplikasi: token tema
  `KioskTheme` (dark/light), tombol switch di header idle, dan aset
  `assets/logo_header_light.png` (teks gelap, ikon hijau utuh). Overlay
  kamera/foto tetap gelap agar keterbacaan terjaga.
- In-app updater: cek rilis GitHub, download, verifikasi, dan install, plus
  halaman konfigurasi updater di config page.
- Klasifikasi masker dipindah ke worker isolate agar UI tidak tersendat.

### Fixed

- Audit runtime kiosk: retry kamera, guard sesi, carousel, dan isolate.

## [2.5.1] - 2026-12-09

### Changed

- Spec utama diselaraskan dengan perubahan yang sudah dirilis: capability
  `kiosk-config-editor`, `kiosk-carousel`, dan `kiosk-carousel-navigation`
  ditambahkan; `kiosk-configuration` dan `kiosk-runtime` diperbarui.
- Change `kiosk-config-page`, `kiosk-carousel-sync`, `kiosk-titlebar-config`,
  dan `kiosk-carousel-swipe` diarsipkan.

## [2.5.0] - 2026-12-09

### Added

- Pengaturan **Show title bar** di section Basic halaman konfigurasi. Title bar
  bawaan OS hanya tampil saat `fullscreen=false`; default `false` sehingga
  tampilan bawaan tetap tanpa title bar.
- Carousel idle bisa digeser horizontal: geser kiri ke slide berikutnya, geser
  kanan ke slide sebelumnya. Swipe mereset durasi slide dan autoplay tetap jalan.

### Changed

- Halaman konfigurasi hanya menampilkan section **Basic**; section Advanced
  dihapus dari UI.
- Field config baru `title_bar_visible` didokumentasikan di `docs/config.md` dan
  gesture carousel di `docs/carousel.md`.

### Fixed

- Header halaman konfigurasi tidak lagi overflow pada panel sempit.

## [2.4.0] - 2026-12-08

### Added

- Halaman konfigurasi penuh yang dibuka dari idle dengan 10 tap pada jam
  (jeda maksimal 400 ms).
- Penyimpanan config ke file user-writable `%LOCALAPPDATA%/AREA31 Kiosk/`,
  dengan backup dan atomic write.
- Tombol **Restart Now** setelah konfigurasi berhasil disimpan.
- Scanner dan video carousel dijeda saat halaman config terbuka.

### Changed

- Check-out langsung mengirim status `out` tanpa foto, deteksi wajah, gate
  masker, retry, atau override.
- Fase `checkoutCapturing` dan `checkoutValidating` dihapus; live face overlay
  tidak aktif di layar Check Out.
- `CaptureFlow` hanya menangani Check In.
- Urutan config: `KIOSK_CONFIG` → user config → working directory/exe dir.

### Fixed

- Config hasil edit tidak tertimpa upgrade installer.
- Spec `visitor-checkin` dan `kiosk-runtime` diselaraskan dengan alur checkout
  tanpa foto.

## [2.3.0] - 2026-12-08

### Added

- Dukungan scanner serial (`scanner_port`) memakai `flutter_libserialport`,
  dengan konfigurasi 8 data bit, no parity, 1 stop bit, dan tanpa flow control.
- Input serial otomatis diteruskan ke alur scan idle; scanner harus mengirim
  akhiran CR dan/atau LF.
- Dokumentasi konfigurasi scanner serial untuk Windows `COMx` dan Linux
  `/dev/ttyUSB*`.

### Changed

- Scanner HID tetap menjadi default jika `scanner_port` kosong.
- `scanner_baud_rate` tetap opsional dengan default `9600`.

## [2.2.0] - 2026-12-08

### Added

- Sinkronisasi carousel idle dari `GET /api/kiosk/carousel` memakai Basic Auth
  perangkat.
- Cache carousel di SQLite lokal; layar idle selalu membaca data dari cache,
  bukan langsung dari respons API.
- Unduhan media image/video ke storage lokal dengan file sementara dan rename
  atomik.
- Sinkronisasi startup dan setiap awal jam dinding.
- Dukungan slide image (12 detik) dan video (diputar penuh) di carousel idle.
- Fallback ke `welcome_media` config bila cache masih kosong atau sync gagal.
- Dokumentasi `docs/carousel.md`.

### Changed

- `MediaCubit` memuat cache lokal lebih dulu dan memperbarui carousel setelah
  sync selesai tanpa mengulang slide yang masih aktif.
- `WelcomeMediaItem` mendukung `media_type` image/video; config lama tetap
  dianggap video.
- `KioskPlayer` mendapat operasi `stop` dan sinyal selesai putar.
- Dependency baru: `sqflite_common_ffi`, `sqlite3_flutter_libs`,
  `path_provider`, dan `path`.

### Fixed

- Carousel tidak kembali memutar media lama setelah sync ketika kiosk sedang
  pause di layar verifikasi.
- File media yang hilang diunduh ulang; item yang dihapus dari API dibersihkan
  dari database dan storage lokal.
- Cache lama dipertahankan saat API gagal atau mengembalikan daftar kosong.

## [2.1.1] - 2026-12-04

### Changed

- Layar idle menampilkan langkah alur di atas kartu scan.
- Kartu scan dipersempit menjadi 400 px dan diposisikan rata tengah.
- Footer menampilkan versi aplikasi sebenarnya dari metadata build
  (`v2.1.1+5`), bukan teks statis `v1.0`.

### Fixed

- Kanvas kiosk mengisi layar yang lebih besar atau lebih kecil sambil menjaga
  rasio desain 768x1366, sehingga tidak lagi berhenti di ukuran tengah.

## [2.1.0] - 2026-12-04

### Added

- Backend kamera UVC `flutter_ffi_uvc` untuk Linux dan Windows, menggantikan
  `camera`/`camera_windows`.
- Live face overlay dengan BlazeFace: bounding box wajah dan badge
  `NO FACE`/`FACE DETECTED`.
- Pemeriksaan masker saat Check In/Check Out; masker terdeteksi menjadi
  peringatan yang dapat dicoba ulang atau di-override petugas.
- Capture foto check-out dan gate validasi yang sama dengan check-in.
- Warning CRM spesifik untuk visitor `out`, belum divalidasi, validasi level
  satu belum selesai, kode tidak ditemukan, autentikasi gagal, dan checkout
  yang diblokir restricted area.
- Prototipe detector AIZOO face-mask beserta test dan benchmark Windows
  (belum diaktifkan di pipeline live).

### Changed

- Live overlay tidak lagi menjalankan klasifikasi masker setiap frame; masker
  hanya diperiksa sekali saat capture.
- `Mask On` diperlakukan sebagai warning (`0.3`), bukan kegagalan yang selalu
  memblokir. Wajah tidak terdeteksi atau mata tertutup tetap memblokir.
- Deteksi wajah memakai letterbox agar rasio wajah tidak terdistorsi, memilih
  wajah terbesar, dan mengikuti transform preview UVC.
- Dependensi `camera` dan `camera_windows` dihapus.

### Fixed

- Preview kamera tidak lagi freeze saat wajah terdeteksi.
- Bounding box wajah lebih sejajar dengan preview dan tidak terbalik karena
  perbedaan mirror/transform.
- Checkout tidak lagi menampilkan error generik saat diblokir restricted area.
- Respons CRM non-200 tidak lagi membuang status/body yang menjelaskan alasan
  penolakan.

## [2.0.2] - 2026-12-02

### Fixed

- Fullscreen di Windows kini diterapkan setelah window benar-benar tampil,
  diverifikasi lewat `isFullScreen`, diulang setelah frame pertama dan 2 detik
  kemudian, serta `alwaysOnTop` dipasang setelah fullscreen. Sebelumnya
  `fullScreen` pada `WindowOptions` bisa diabaikan/di-reset Windows sehingga
  kiosk tampil sebagai window 768x1366.

## [2.0.1] - 2026-12-02

Rilis ini mengganti tampilan kiosk lama (paritas Qt) dengan desain dark amber
768x1366 dan memodernisasi arsitektur aplikasi.

### Added

- Desain kiosk baru: header logo AREA31, kartu video dengan slider, kartu scan
  QR, langkah alur, dan petunjuk lokasi scanner di bawah layar.
- Layar verifikasi baru: panduan oval wajah, kartu detail pengunjung, CTA
  `Check In`/`Check Out` amber.
- Modal overlay untuk loading, sukses, denied, dan error di atas layar dasar,
  dengan scrim 72%.
- Konfigurasi `welcome_media` berupa array slide (`source`, `poster`, `title`,
  `subtitle`, `duration_ms`) dengan dukungan aset, `file://`, dan `http(s)://`.
- `MediaCubit`/`MediaState` dan port `KioskPlayer` untuk pemutaran multi-video,
  fallback poster, auto-skip, dan jeda di luar idle.
- `KioskCubit`/`KioskState` immutable dengan `BlocObserver` (debug) dan
  `BlocListener` untuk audio/auto-capture.
- Struktur feature-first: `features/{kiosk,face,camera,media}` dan `core`.
- `bootstrap.dart` sebagai composition root; `app.dart` hanya widget tree.
- Token desain di `core/ui/theme` beserta test kontras WCAG.
- Dokumentasi `docs/architecture.md`, `docs/ui-design.md`, dan `design/`
  (file FigCraft + ekspor PNG).
- Golden test untuk idle, verifikasi, dan empat modal status.

### Changed

- State management UI dari `ChangeNotifier` ke Cubit (`bloc`, `flutter_bloc`).
- Idle/verifikasi memakai token dan komponen baru (`KioskButton`, `KioskCard`,
  `KioskModalCard`, `StatusChip`).
- `welcome_video_path` kini benar-benar dipakai sebagai fallback satu slide dan
  ditandai deprecated.
- Tiga file config contoh memuat `welcome_media`.
- Area close transparan dirender sekali di `KioskShell` dan tetap aktif saat
  modal tampil.

### Removed

- Acuan paritas Qt (`docs/ui-parity.md`) dan golden lama.
- Layar penuh terpisah untuk loading/sukses/denied/error; diganti modal overlay.
- File mati (`result_screen.dart`, `welcome_media.dart`).

### Fixed

- Video sambutan tidak lagi hardcode ke `assets/video/intro.mp4`.
- Tombol dan konten modal tidak overflow pada kanvas 768x1366.
- Denied tidak lagi memakai teks berkedip.

### Upgrade notes

- Config lama tetap valid: bila `welcome_media` tidak ada/kosong, kiosk memakai
  `welcome_video_path`.
- Build number naik menjadi `2`; installer Windows mengikuti versi `2.0.1`.
