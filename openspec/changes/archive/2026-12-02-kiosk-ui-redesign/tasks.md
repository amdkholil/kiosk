# Tasks

## 1. Restrukturisasi struktur folder

- [x] 1.1 Buat struktur `lib/core` + `lib/features/{kiosk,face,camera,media}/{domain,data,presentation}` dan pindahkan file sesuai tabel di `design.md` tanpa mengubah logika; verifikasi `flutter analyze` bersih dan tidak ada impor lama (`lib/ui/`, `lib/platform/`) yang tersisa
- [x] 1.2 Pecah `lib/app.dart` menjadi `lib/bootstrap.dart` (composition root) dan `lib/app.dart` (widget tree); verifikasi `flutter test test/integration/kiosk_flow_test.dart` dan alur `ConfigErrorApp` tetap lulus
- [x] 1.3 Hapus file mati (`result_screen.dart`, `welcome_media.dart`, `camera_preview.dart`) setelah `grep` memastikan tidak ada referensi; verifikasi `flutter analyze` dan `flutter test` lulus
- [x] 1.4 Pindahkan test mengikuti struktur baru (`test/features/...`, `test/core/...`) dan sesuaikan path golden; verifikasi `flutter test` lulus dengan jumlah test yang sama atau lebih
- [x] 1.5 Tulis `docs/architecture.md` berisi prinsip feature-first, aturan dependensi, dan tabel pemetaan; verifikasi setiap path yang disebut benar-benar ada

## 2. State management Cubit (kiosk)

- [x] 2.1 Tambah `bloc`, `flutter_bloc`, dan `bloc_test` ke `pubspec.yaml`; verifikasi `flutter pub get` dan `flutter analyze` berhasil
- [x] 2.2 Buat `KioskState` immutable dengan `copyWith` dan value equality (phase, visitor, gateResult, errorMessage, awaitingOverride, pendingPhotoBase64, lastAction); verifikasi unit test equality dan `copyWith` di `test/features/kiosk/presentation/`
- [x] 2.3 Ubah `KioskController` menjadi `KioskCubit` yang membungkus `KioskStateMachine` dan service yang sama; verifikasi 12 skenario lama dipindahkan ke `bloc_test` dan urutan state-nya sama
- [x] 2.4 Ganti deteksi `_lastPhase` di `app.dart` dengan `BlocListener` untuk audio prompt, auto-capture, dan auto-return; verifikasi `flutter test test/integration/kiosk_flow_test.dart` lulus
- [x] 2.5 Daftarkan `BlocProvider`/`BlocObserver` di `bootstrap.dart` (observer hanya debug); verifikasi tidak ada `ChangeNotifier` yang tersisa untuk state kiosk dan `flutter analyze` bersih

## 3. Fondasi aset dan tema

- [x] 3.1 Daftarkan `assets/logo_header.png` di `pubspec.yaml` dan verifikasi `flutter pub get` berhasil serta test aset memuat logo baru
- [x] 3.2 Tambah token warna, tipografi, radius, dan spacing di `lib/core/ui/theme/` lalu verifikasi dengan unit test kontras (teks >= 4.5:1, kontrol >= 3:1) yang lulus
- [x] 3.3 Ganti `AppTheme.dark()` dan `KioskColors` agar memakai token baru, lalu verifikasi `flutter analyze` bersih dan tidak ada referensi warna lama (`00BFFF`, `FF0000`, `FFFF00`) di `lib/`
- [x] 3.4 Tambah widget primitif bersama (`KioskButton`, `KioskCard`, `KioskModal`, `StatusChip`) di `lib/core/ui/widgets/` dan verifikasi dengan widget test ukuran target sentuh minimal 56x56

## 4. Layar idle

- [x] 4.1 Implementasi header logo, kartu video (overlay judul/subjudul + dot), kartu scan QR dengan panah, langkah alur, pill "QR SCANNER IS BELOW THE SCREEN", dan footer pada kanvas 768x1366; verifikasi lewat widget test yang memeriksa keberadaan dan posisi elemen kunci
- [x] 4.2 Hubungkan dot slider ke jumlah media dari konfigurasi dan sembunyikan dot saat hanya ada satu media; verifikasi dengan widget test untuk 0, 1, dan 3 media
- [x] 4.3 Animasi chevron dan transisi dot mengikuti `TickerMode` sehingga berhenti di luar idle; verifikasi dengan widget test yang memastikan tidak ada ticker aktif saat fase non-idle
- [x] 4.4 Buat golden `idle.png` baru pada 768 dan 384 dan hapus golden `home.png`; verifikasi `flutter test test/features/kiosk/presentation/goldens` lulus

## 5. Layar verifikasi

- [x] 5.1 Implementasi header, kartu kamera dengan oval wajah dan corner bracket, kartu detail pengunjung (nama, perusahaan, status, visit ID, purpose, site), serta tombol CTA amber; verifikasi dengan widget test untuk status `waiting` dan `in`
- [x] 5.2 Terapkan gaya tombol `Check In` terisi dan `Check Out` outline dengan area sentuh minimal 56x56; verifikasi lewat widget test ukuran target dan label
- [x] 5.3 Pastikan preview kamera yang belum siap tetap menampilkan panduan oval dan status yang jelas; verifikasi dengan widget test `cameraReady=false`
- [x] 5.4 Buat golden `verify-checkin.png` dan `verify-checkout.png`; verifikasi `flutter test test/features/kiosk/presentation/goldens` lulus

## 6. Modal overlay dan shell

- [x] 6.1 Ubah `KioskShell` menjadi pola base screen + scrim + modal + hotspot close memakai `BlocSelector`, tanpa mengubah `KioskStateMachine`; verifikasi dengan widget test bahwa `IdleScreen`/`VerifyScreen` tetap ada di tree saat modal tampil
- [x] 6.2 Implementasi empat kartu modal (loading, success, denied, error) beserta isi dan aksinya; verifikasi widget test per status dan golden `modal-loading/success/denied/error.png`
- [x] 6.3 Pastikan scrim menyerap tap ke layar dasar tetapi hotspot close transparan tetap berfungsi; verifikasi dengan widget test tap di luar kartu dan tap pada area close
- [x] 6.4 Pastikan modal denied tidak memakai teks berkedip dan modal error menampilkan pesan/kode kegagalan; verifikasi dengan widget test isi teks

## 7. Media sambutan

- [x] 7.1 Tambah model `WelcomeMediaItem` + parsing `welcome_media` dengan fallback `welcome_video_path`, default durasi 12000, dan pesan error berindeks; verifikasi dengan unit test di `test/core/config/app_config_test.dart`
- [x] 7.2 Implementasi normalisasi URI (aset, `file://`, `http(s)://`, path absolut Windows/POSIX) dan tolak path relatif non-aset; verifikasi dengan unit test tabel normalisasi di `lib/features/media/data/media_uri.dart`
- [x] 7.3 Definisikan port `KioskPlayer` dan implementasi `MediaKitPlayer`; verifikasi dengan unit test adapter memakai player palsu dan `flutter analyze` bersih
- [x] 7.4 Implementasi `MediaCubit` + `MediaState` dengan timer per slide, poster fallback, auto-skip setelah 5 detik gagal, pause/resume, dan `close()`; verifikasi dengan unit test `bloc_test` memakai `KioskPlayer` palsu
- [x] 7.5 Sambungkan `MediaCubit` ke `bootstrap.dart` dan `BlocListener` fase kiosk sehingga media hanya berputar saat idle dan dilanjutkan dari slide terakhir; verifikasi dengan widget test dan `test/integration/kiosk_flow_test.dart`

## 8. Konfigurasi dan aset contoh

- [x] 8.1 Perbarui `config/kiosk_config.json`, `config/kiosk_config.example.json`, dan `config/kiosk_config.linux.json` dengan array `welcome_media` (aset, file, HTTP); verifikasi ketiganya dimuat oleh `AppConfig` melalui test
- [x] 8.2 Dokumentasikan skema `welcome_media`, skema URI yang didukung, dan status deprecated `welcome_video_path` di `docs/config.md`; verifikasi contoh di dokumen cocok dengan file config yang diuji

## 9. Dokumentasi dan pembersihan

- [x] 9.1 Ganti `docs/ui-parity.md` dengan `docs/ui-design.md` yang merujuk `design/README.md` dan token baru; verifikasi tidak ada referensi paritas Qt yang tersisa di `docs/` dan `README.md`
- [x] 9.2 Hapus `test/ui/ui_parity_test.dart` dan golden lama (`home/verify/denied/error/canvas`) yang sudah digantikan; verifikasi `flutter test test/features` hanya menjalankan test baru
- [x] 9.3 Perbarui `test/features/kiosk/presentation/kiosk_shell_test.dart` dan `test/integration/kiosk_flow_test.dart` untuk state/key/label baru; verifikasi seluruh alur scan → verify → check-in dan check-out lulus

## 10. Verifikasi integrasi

- [x] 10.1 Jalankan `flutter analyze` dan `flutter test`; verifikasi tidak ada error/warning baru dan seluruh test lulus
- [x] 10.2 Jalankan `openspec validate kiosk-ui-redesign --strict`; verifikasi change valid tanpa warning
- [x] 10.3 Jalankan kiosk di Linux (`KIOSK_DEMO=true`, `KIOSK_CONFIG=config/kiosk_config.linux.json`) dan verifikasi idle, modal loading/success/denied/error, serta perpindahan slide media secara manual

## Workflow follow-up

- Arsipkan change setelah review dan seluruh task selesai.
- Verifikasi hasil arsip dan pastikan spec `kiosk-ui`, `kiosk-configuration`, dan `kiosk-runtime` tergabung dengan benar.
