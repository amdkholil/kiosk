# Tasks

## 1. State machine

- [x] 1.1 Tambahkan `KioskPhase.checkoutCapturing` dan `KioskPhase.checkoutValidating` beserta transisi `checkoutRequested`, `captureCompleted`, `validationPassed`, `validationWarned`, `validationFailed`, `overrideRequested`, dan `captureFailed`; verifikasi test transisi seluruh fase.
- [x] 1.2 Perbarui test state machine untuk alur checkout baru dan pastikan `resetToIdle` tetap berlaku dari semua fase.

## 2. Cubit dan payload checkout

- [x] 2.1 Ubah `KioskCubit.requestCheckout()` agar masuk ke `checkoutCapturing`, bukan langsung submit; verifikasi checkout tidak memanggil CRM sebelum capture.
- [x] 2.2 Ubah `submitCapture` agar menjalankan gate yang sama dan memanggil `_submitCheckout(photoBase64)` saat fase checkout; verifikasi payload `photo_data` berisi base64 baru, `checkin_at` lama, dan `checkout_at` baru.
- [x] 2.3 Perbarui `overrideAndSubmit` dan `retryCapture` untuk fase checkout; verifikasi warning menyediakan override/retry dan kegagalan kembali ke `checkoutReady`.

## 3. UI shell

- [x] 3.1 Perbarui `KioskShell` agar `checkoutCapturing` memasang `_AutoCapture` dan `checkoutValidating` menampilkan `ValidationOverlay`, dengan label Check Out; verifikasi widget test alur checkout.
- [x] 3.2 Pastikan fase baru ditangani di semua `switch (KioskPhase)` dan `_modalFor`; verifikasi `flutter analyze`.

## 4. Foto checkout dan regresi

- [x] 4.1 Hapus fallback `photo` pada `VisitorDetail.photoData` dan tambahkan test bahwa path `photo` tidak dipakai sebagai `photo_data`; verifikasi payload checkout memakai foto baru.
- [x] 4.2 Tambahkan test regresi untuk JSON checkout yang hanya memiliki `photo` path dan `status=in`; verifikasi checkout tetap bisa capture dan mengirim foto baru.
- [x] 4.3 Perbarui test cubit/shell yang masih mengharapkan checkout mengirim foto lama; verifikasi seluruh test lulus.

## 5. Verifikasi

- [x] 5.1 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh suite lulus.
- [x] 5.2 Uji manual di Linux dengan kamera: scan pengunjung `in`, Check Out, capture baru, gate, override bila warning, `PUT status=out` dengan foto baru, dan layar sukses.

## Workflow follow-up

- Arsipkan change setelah implementasi dan verifikasi selesai.
