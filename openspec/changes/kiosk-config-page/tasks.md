# Tasks

## 1. Lokator dan penyimpanan config

- [x] 1.1 Implementasikan `ConfigLocator` dengan precedence `KIOSK_CONFIG` → user config → working dir → exe dir; verifikasi test untuk setiap precedence dan user config rusak.
- [x] 1.2 Implementasikan `ConfigStore.loadMap()`, `apply(Map patch)`, `validate`, dan `save` dengan backup + atomic write; verifikasi test field lama tetap ada dan temp dibersihkan saat gagal.
- [x] 1.3 Ubah `main.dart` memakai `ConfigLocator` dan teruskan path/config ke `KioskServices`; verifikasi `flutter analyze` dan config error app masih berfungsi.

## 2. Gesture pembuka

- [x] 2.1 Tambahkan `SecretTapDetector` dengan 10 tap, jeda maksimal 400 ms, dan jam bisa disuntik; verifikasi test 10 tap sukses, 9 tap gagal, dan jeda >400 ms mereset.
- [x] 2.2 Pasang detector pada `_Clock` dan teruskan callback `onOpenConfig` dari `IdleScreen`; verifikasi widget test jam masih menampilkan waktu dan callback hanya dipanggil setelah 10 tap.
- [x] 2.3 Pastikan gesture hanya aktif di idle; verifikasi widget test saat phase verifikasi tap jam tidak membuka config.

## 3. Halaman config

- [x] 3.1 Buat `ConfigPage` sebagai halaman penuh dengan navigasi kembali, bukan modal/dialog; verifikasi widget test route dan tombol kembali.
- [x] 3.2 Implementasikan section Basic untuk field CRM, scanner, kamera, fullscreen, manual entry, dan idle timeout; verifikasi widget test field tampil dan nilai awal terisi.
- [x] 3.3 Implementasikan section Advanced untuk shadow mode, notifikasi, timeout, retry, pass ratio, dan face thresholds; verifikasi widget test field advanced tampil.
- [x] 3.4 Sembunyikan password dengan opsi reveal; verifikasi widget test password tidak tampil sebagai teks biasa secara default.
- [x] 3.5 Validasi input sebelum simpan dan tampilkan error; verifikasi test URL invalid, angka invalid, dan rasio di luar 0..1 tidak disimpan.
- [x] 3.6 Simpan config lewat `ConfigStore` dan tampilkan status "restart diperlukan"; verifikasi test save sukses dan config terbaca ulang.

## 4. Integrasi runtime

- [x] 4.1 Tambahkan `configOpen` notifier di `KioskServices`; verifikasi test state berubah saat buka/tutup halaman config.
- [x] 4.2 Jeda video carousel saat config terbuka dan lanjutkan saat ditutup; verifikasi test `MediaCubit.pause`/`play`.
- [x] 4.3 Jeda scanner serial/HID saat config terbuka dan lanjutkan saat ditutup; verifikasi test langganan serial dan helper input.
- [x] 4.4 Implementasikan tombol **Restart Now** hanya aktif setelah simpan berhasil, lalu relaunch process dan keluar; verifikasi test tombol nonaktif/aktif dan strategi restart dapat diuji.
- [x] 4.5 Pastikan halaman config ditutup dengan aman saat restart atau pop route; verifikasi widget test tidak ada callback ganda.

## 5. Verifikasi dan dokumentasi

- [x] 5.1 Tambahkan unit test `ConfigLocator`, `ConfigStore`, dan gesture; verifikasi test baru lulus.
- [x] 5.2 Tambahkan widget test halaman config, validasi, dan save; verifikasi test baru lulus.
- [x] 5.3 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh suite lulus.
- [ ] 5.4 Uji Windows: edit config, restart, scanner HID/serial, video pause/resume, dan upgrade installer tidak menimpa user config.
- [x] 5.5 Dokumentasikan halaman config, path user config, precedence, dan tombol restart; verifikasi dokumen sesuai perilaku.

## Workflow follow-up

- Arsipkan change setelah verifikasi Windows selesai.
- Verifikasi spec `kiosk-config-editor` dan `kiosk-configuration` hasil arsip.
