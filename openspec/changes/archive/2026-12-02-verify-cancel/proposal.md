# Proposal

## Why

Layar verifikasi hanya punya satu aksi (`Check In`/`Check Out`). Jika pengunjung salah scan atau berubah pikiran, tidak ada cara kembali ke idle selain menunggu auto-return atau menutup aplikasi lewat hotspot tersembunyi.

## What Changes

- Tambah tombol sekunder **Cancel** bergaya ghost di bawah CTA utama layar verifikasi.
- Menekan Cancel memanggil `KioskCubit.reset()` sehingga kembali ke idle dan membatalkan scan/timer.
- Tombol hanya tampil saat aksi utama tersedia (`checkinReady`/`checkoutReady`); disembunyikan saat capture, validasi, submit, dan modal status.
- Catatan privasi digeser ke bawah agar tidak bertabrakan.
- Tambah test widget dan golden verify.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

- `kiosk-ui`: menambah requirement aksi batal pada layar verifikasi.

## Impact

- `lib/features/kiosk/presentation/verify/verify_screen.dart`
- `lib/features/kiosk/presentation/kiosk_shell.dart` (meneruskan `onCancel`)
- `test/features/kiosk/presentation/verify/*`
- Golden `verify_checkin.png`/`verify_checkout.png`
