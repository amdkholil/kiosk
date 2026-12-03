# Tasks

## 1. Pemetaan respons 409

- [x] 1.1 Tambahkan `CrmErrorKind.restrictedAreaActive`.
- [x] 1.2 Di `CrmApi.updateStatus`, parse body JSON pada HTTP 409 dan lempar `restrictedAreaActive` jika `code` bernilai `active_restricted_area`; selain itu tetap error HTTP.
- [x] 1.3 Pastikan body 409 non-JSON dan kode lain tetap menjadi error HTTP tanpa crash.

## 2. Penanganan di kiosk

- [x] 2.1 Petakan `restrictedAreaActive` ke pesan checkout diblokir di `KioskCubit._messageFor`.

## 3. Tampilan modal

- [x] 3.1 Perbarui `ErrorModal` agar pesan restricted area memakai judul `Checkout blocked` dan kode `ERR_RESTRICTED`.

## 4. Test dan verifikasi

- [x] 4.1 Tambahkan test API untuk 409 `active_restricted_area`, 409 kode lain, dan body non-JSON.
- [x] 4.2 Tambahkan test cubit checkout ditolak dan widget ErrorModal.
- [x] 4.3 Tambahkan skenario 409 pada mock CRM dan dokumentasi uji manual.
- [x] 4.4 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh suite lulus.

## Workflow follow-up

- Arsipkan change setelah implementasi dan verifikasi selesai.
