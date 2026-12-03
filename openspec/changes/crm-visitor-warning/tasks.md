# Tasks

## 1. Parsing respons 400

- [x] 1.1 Tambahkan `CrmErrorKind.visitorRejected`, `visitorNotFound`, dan `notAuthenticated` serta field `visitor`/`serverStatus` pada `CrmException`; verifikasi compile.
- [x] 1.2 Ubah `CrmApi.getVisitorDetail` agar membaca body JSON pada non-200; jika data visitor ada, lempar `visitorRejected`; jika `status=ERROR`, lempar `visitorNotFound`; jika `Not Authentication`, lempar `notAuthenticated`; selain itu HTTP error biasa.
- [x] 1.3 Pastikan body non-JSON/HTML pada 400 tetap menjadi error HTTP dan tidak crash; verifikasi dengan test.

## 2. Penanganan di kiosk

- [x] 2.1 Tangani `visitorRejected` di `KioskCubit.scan`: simpan visitor, jalankan `verifyDenied`, dan tampilkan `DeniedModal`; verifikasi status out dan belum validasi.
- [x] 2.2 Petakan `visitorNotFound` dan `notAuthenticated` ke pesan error spesifik; verifikasi phase error dan teks pesan.
- [x] 2.3 Petakan HTTP 400 generik ke `Permintaan ditolak server [1004] !`; verifikasi 404 tetap `Data Not Found !`.

## 3. Tampilan modal

- [x] 3.1 Perbarui `ErrorModal` agar mengenali pesan kode tidak ditemukan dan autentikasi sebagai judul yang sesuai.
- [x] 3.2 Pastikan `DeniedModal` menampilkan “already closed” untuk out dan “not been validated” untuk waiting/in; verifikasi widget test.

## 4. Test dan verifikasi

- [x] 4.1 Tambahkan test `CrmApi` untuk 400 out, `Not Validation`, `Not Validation Level One`, `ERROR`, `Not Authentication`, dan 400 generik.
- [x] 4.2 Tambahkan test cubit untuk rejection visitor, not found, auth, dan 400 generik.
- [x] 4.3 Jalankan `flutter analyze` dan `flutter test`; verifikasi seluruh suite lulus.
- [ ] 4.4 Uji manual dengan kode `out`, belum validasi, tidak ditemukan, dan kredensial salah; verifikasi modal yang muncul sesuai.

## Workflow follow-up

- Arsipkan change setelah implementasi dan verifikasi selesai.
