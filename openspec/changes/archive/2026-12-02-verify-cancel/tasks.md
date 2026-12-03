# Tasks

## 1. Implementasi

- [x] 1.1 Tambah `onCancel` di `VerifyScreen` dan render `KioskButton` ghost `Cancel` 240x56 di (264,1240); geser catatan privasi ke 1316; verifikasi `flutter analyze` bersih
- [x] 1.2 Teruskan `cubit.reset` dari `KioskShell` dan pastikan tombol hanya tampil saat `!hideAction`; verifikasi dengan widget test

## 2. Test

- [x] 2.1 Widget test: Cancel tampil saat `checkinReady`, menekan tombol memanggil `onCancel`, dan tidak tampil saat `hideAction`; verifikasi test lulus
- [x] 2.2 Widget test shell: Cancel mengembalikan layar ke idle dan menghapus data pengunjung; verifikasi test lulus
- [x] 2.3 Regenerasi golden `verify_checkin.png` dan `verify_checkout.png`; verifikasi `flutter test` golden lulus

## 3. Verifikasi

- [x] 3.1 Jalankan `flutter test test/features/kiosk/presentation/verify` dan `flutter analyze`; verifikasi lulus
- [x] 3.2 Jalankan `openspec validate verify-cancel --strict`; verifikasi change valid

## Workflow follow-up

- Commit, push, dan build hanya setelah diminta.
