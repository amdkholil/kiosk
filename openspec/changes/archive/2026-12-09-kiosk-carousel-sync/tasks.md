# Tasks

## 1. Dependency dan database lokal

- [x] 1.1 Tambahkan `sqflite_common_ffi`, `sqlite3_flutter_libs`, `path_provider`, dan `path`; inisialisasi FFI database factory; verifikasi `flutter pub get` dan `flutter analyze`.
- [x] 1.2 Implementasikan pembukaan database di application support directory beserta skema `carousel_items` dan `sync_state`; verifikasi test membuka DB di direktori sementara dan membaca skema.
- [x] 1.3 Implementasikan repository load/upsert/delete/read item carousel; verifikasi test round-trip item dan update item yang sama.

## 2. API carousel

- [x] 2.1 Implementasikan `CarouselApi` dengan Basic Auth, parsing field wajib, dan resolve `media_url` relatif terhadap `crm_base_url`; verifikasi test URL relatif, absolut, dan respons invalid.
- [x] 2.2 Verifikasi respons HTTP gagal, body bukan JSON, dan `results` kosong tidak menimpa cache; tambahkan test API terkait.

## 3. Download media dan cleanup

- [x] 3.1 Implementasikan downloader stream ke file sementara lalu rename atomik, simpan `local_path`; verifikasi test unduhan sukses dan file final terbentuk.
- [x] 3.2 Verifikasi unduhan gagal tidak meninggalkan file final/parsial yang dipakai; test file sementara dibersihkan.
- [x] 3.3 Implementasikan cleanup item dan file lokal yang tidak ada di respons API; verifikasi test file lama terhapus dan file yang masih dipakai tetap ada.

## 4. Sinkronisasi dan penjadwalan

- [x] 4.1 Implementasikan `sync()` yang membandingkan `updated_at`, mengunduh hanya item baru/berubah, menulis DB dalam transaksi, dan membaca ulang hasil final; verifikasi test item baru, berubah, tidak berubah, dan file hilang.
- [x] 4.2 Implementasikan penjadwalan startup + awal jam dinding, termasuk hitung ulang saat jadwal terlewat; verifikasi test dengan clock palsu.
- [x] 4.3 Integrasikan startup ke `MediaCubit`: baca cache, fallback `welcome_media` bila kosong, jalankan sync background, dan pertahankan slide aktif bila masih ada; verifikasi test cubit.

## 5. Playback image dan video

- [x] 5.1 Perluas `WelcomeMediaItem`/`MediaState` dengan tipe media dan path lokal; verifikasi test serialisasi/mapping item config lama tetap video.
- [x] 5.2 Tambahkan sinyal selesai putar pada `KioskPlayer`/`MediaKitPlayer`; verifikasi video diputar penuh dan image memakai timer 12 detik.
- [x] 5.3 Perbarui UI idle untuk menampilkan `Image.file` atau video lokal, termasuk judul, subjudul, dot, dan fallback saat media gagal; verifikasi widget test/golden.
- [x] 5.4 Verifikasi sync saat slide berjalan tidak memutus playback jika item masih ada dan memilih slide valid bila item dihapus.

## 6. Verifikasi dan dokumentasi

- [x] 6.1 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh suite lulus.
- [ ] 6.2 Uji di Windows: sync endpoint asli, cache tetap setelah restart, image tampil, video penuh, mode offline, dan cleanup file.
- [x] 6.3 Dokumentasikan lokasi database/media, jadwal sync, fallback, dan perilaku kegagalan; verifikasi dokumen sesuai implementasi.

## Workflow follow-up

- Arsipkan change setelah verifikasi Linux/Windows selesai.
- Verifikasi spec `kiosk-carousel` hasil arsip.
