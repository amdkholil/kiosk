# Tasks

## 1. Config field

- [x] 1.1 Tambahkan `title_bar_visible` ke `AppConfig` dengan default `false` dan parser boolean yang sudah ada; verifikasi test config minimal dan variasi boolean.
- [x] 1.2 Pastikan field baru tidak mengubah validasi config lain; verifikasi test validasi config tetap lulus.

## 2. Perilaku jendela

- [x] 2.1 Ekstrak penentu `TitleBarStyle` ke helper murni dengan aturan fullscreen menang dan `title_bar_visible` hanya dipakai saat tidak fullscreen; verifikasi test helper untuk empat kombinasi.
- [x] 2.2 Pakai helper tersebut di `main.dart` saat menyusun `WindowOptions`; verifikasi `flutter analyze`.

## 3. Halaman config

- [x] 3.1 Tambahkan switch `Show title bar` ke section Basic `ConfigPage`; verifikasi widget test switch tampil dan key `config-title_bar_visible`.
- [x] 3.2 Masukkan nilai switch ke patch `ConfigStore.save`; verifikasi test patch menyimpan `title_bar_visible`.
- [x] 3.3 Pastikan switch tidak muncul di Advanced/konfigurasi lain; verifikasi widget test tidak ada field advanced.

## 4. Dokumentasi dan verifikasi

- [x] 4.1 Dokumentasikan `title_bar_visible`, default, dan interaksinya dengan `fullscreen` di `docs/config.md`; verifikasi isi dokumen.
- [x] 4.2 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh suite lulus.
- [ ] 4.3 Uji Windows: toggle title bar, restart, fullscreen tetap tanpa title bar, dan kanvas tetap 768x1366.

## Workflow follow-up

- Arsipkan change setelah verifikasi Windows selesai.
- Verifikasi spec `kiosk-configuration` dan `kiosk-runtime` hasil arsip.
