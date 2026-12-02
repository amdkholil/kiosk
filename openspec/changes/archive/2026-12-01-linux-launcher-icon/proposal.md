# Proposal

## Why

Di Linux, kiosk belum menampilkan icon aplikasi sama sekali: window memakai icon generik dan `assets/icon.png` tidak ikut ke bundle. Windows sudah memakai artwork tersebut melalui `app_icon.ico`, sehingga Linux demo tidak konsisten dengan build Windows.

## What Changes

- Mendaftarkan `assets/icon.png` sebagai asset Flutter agar ikut ke bundle Linux.
- Setelah window siap, memanggil `windowManager.setIcon('assets/icon.png')` khusus Linux dan mengabaikan kegagalan icon agar tidak menghentikan alur kiosk.
- Mendokumentasikan batasan: perubahan ini hanya untuk icon window/taskbar/dock; integrasi menu launcher Linux (`.desktop`, hicolor, `StartupWMClass`) tetap di luar scope.
- Menambahkan verifikasi manual pada Linux: icon tampil di window/taskbar dan asset ada di bundle.
- Tidak ada perubahan pada alur check-in, gate wajah, CRM, atau installer Windows.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

- `kiosk-runtime`: menambahkan requirement icon window Linux yang memakai `assets/icon.png` dan tidak boleh menghentikan aplikasi bila pemuatan icon gagal.

## Impact

- **Code**: `lib/main.dart`, `pubspec.yaml`.
- **Assets**: `assets/icon.png` ikut dibundel (saat ini belum terdaftar dan belum di-track).
- **Docs**: `docs/linux-demo.md` menjelaskan icon window dan batasannya.
- **Tests**: verifikasi manual di Linux; tidak ada test otomatis untuk icon native.
- **Platform**: Linux X11/GTK. Di Wayland/GNOME, compositor dapat mengabaikan icon window dan memakai `.desktop`; itu di luar scope.
- **Risks**: `window_manager.setIcon` didokumentasikan untuk Windows, meskipun implementasi Linux tersedia; kegagalan pemuatan icon harus diabaikan dan tidak boleh memblokir startup.
