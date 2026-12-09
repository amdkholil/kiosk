# Tasks

## 1. Navigasi cubit

- [x] 1.1 Tambahkan `MediaCubit.previous()` dengan wrap-around, pembatalan timer, buka media, dan penjadwalan ulang; verifikasi test untuk slide pertama dan terakhir.
- [x] 1.2 Pastikan `next()`/`previous()` mereset durasi image dan video; verifikasi test timer/playback token.

## 2. Gesture UI

- [x] 2.1 Tambahkan `onSwipeLeft`/`onSwipeRight` ke `IdleScreen` dan `_HeroCard` dengan threshold 80 px + dominasi horizontal; verifikasi widget test geser kiri, kanan, vertikal, dan satu slide.
- [x] 2.2 Pastikan gesture tidak mengganggu jam, tombol, atau input scanner; verifikasi widget test interaksi terkait.
- [x] 2.3 Pastikan `NoVideoControls` tetap aktif; verifikasi widget test kinematic video.

## 3. Wiring

- [x] 3.1 Teruskan callback dari `KioskShell._buildIdle` ke `cubit.next`/`cubit.previous`; verifikasi widget test di shell.

## 4. Verifikasi

- [x] 4.1 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh suite lulus.
- [ ] 4.2 Uji Windows/Linux dengan image dan video: swipe kiri/kanan, autoplay tetap jalan, satu slide diabaikan.
- [x] 4.3 Dokumentasikan gesture carousel bila diperlukan; verifikasi dokumen sesuai perilaku.

## Workflow follow-up

- Arsipkan change setelah verifikasi selesai.
- Verifikasi spec `kiosk-carousel-navigation` hasil arsip.
