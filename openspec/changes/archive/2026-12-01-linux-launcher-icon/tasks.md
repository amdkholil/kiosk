# Tasks

## 1. Asset icon Linux

- [x] 1.1 Tambahkan `assets/icon.png` ke daftar `assets` di `pubspec.yaml` dan pastikan file tersebut ikut di-track git; verifikasi dengan menjalankan `./tools/build_linux.sh` lalu memastikan `build/linux/x64/release/bundle/data/flutter_assets/assets/icon.png` ada.
- [x] 1.2 Pastikan `assets/icon.png` yang dipakai adalah artwork yang sama dengan `windows/runner/resources/app_icon.ico`; verifikasi secara visual atau dengan membandingkan warna dan bentuk logo.

## 2. Pemuatan icon di runtime

- [x] 2.1 Di `lib/main.dart`, setelah window siap, panggil `windowManager.setIcon('assets/icon.png')` hanya ketika `Platform.isLinux`, bungkus dengan penanganan error agar kegagalan icon tidak menghentikan startup; verifikasi dengan `flutter run -d linux` di sesi X11 dan memastikan icon tampil di window/taskbar.
- [x] 2.2 Uji jalur kegagalan dengan mengganti nama `assets/icon.png` sementara; verifikasi aplikasi tetap start dan alur idle tetap berjalan tanpa error yang terlihat pengguna.
- [x] 2.3 Pastikan jalur Windows tidak berubah karena pemanggilan dibatasi `Platform.isLinux`; verifikasi dengan `flutter analyze` dan `flutter test`.

## 3. Dokumentasi

- [x] 3.1 Perbarui `docs/linux-demo.md` dengan perilaku icon window Linux dan batasannya (tanpa `.desktop`, Wayland/GNOME dapat memakai icon generik); verifikasi bahwa langkah dan pernyataan di dokumen sesuai dengan hasil uji manual.

## 4. Verifikasi integrasi

- [x] 4.1 Jalankan `fvm flutter analyze` dan `fvm flutter test`; verifikasi seluruh test yang ada tetap lulus.
- [x] 4.2 Jalankan demo Linux dengan `./tools/run_linux_demo.sh`; verifikasi icon tampil dan alur scan sampai check-in tetap berjalan.

## Workflow follow-up

- Arsipkan change setelah implementasi dan verifikasi Linux selesai.
- Verifikasi spec `kiosk-runtime` hasil arsip memuat requirement icon Linux.
