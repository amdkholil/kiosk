# Tasks

## 1. Live monitor BlazeFace-only

- [x] 1.1 Ubah `FaceMonitor` agar tidak memanggil `LowerFaceClassifier` dan langsung publish box/status setelah BlazeFace; verifikasi unit test monitor tidak memakai mask classifier.
- [x] 1.2 Sederhanakan status live menjadi `NO FACE`/`FACE DETECTED` dan sesuaikan badge; verifikasi widget test status awal, tanpa wajah, dan wajah terdeteksi.
- [x] 1.3 Pastikan box tetap mengikuti wajah pada preview `BoxFit.cover`/mirror dan tidak tampil saat tidak ada wajah; verifikasi widget/golden test box.
- [x] 1.4 Hentikan monitor saat idle/modal/keluar layar dan pastikan state kembali `NO FACE`; verifikasi test lifecycle.
- [x] 1.5 Letterbox frame non-persegi ke input persegi dan pilih wajah terbesar; verifikasi test box pada frame 200x100 dan hasil foto sample.
- [x] 1.6 Gunakan frame yang sudah ditransformasi sesuai `previewTransform` UVC dan jangan membalik box lagi di UI; verifikasi `flutter analyze` dan test widget box.

## 2. Capture gate dan override masker

- [x] 2.1 Ubah mapping `Mask On` menjadi `0.3` (warning) dan sesuaikan test mapping; verifikasi keputusan `warn` saat masker satu-satunya masalah.
- [x] 2.2 Verifikasi `KioskCubit` menampilkan `awaitingOverride` untuk masker dan mengirim status setelah override; verifikasi test cubit.
- [x] 2.3 Verifikasi wajah tidak terdeteksi atau mata gagal tetap `fail`, tanpa override, dan tetap memblokir upload; verifikasi test policy/cubit.
- [x] 2.4 Verifikasi tombol **Try Again** dan **Continue (Override)** muncul sesuai keputusan; verifikasi widget test `ValidationOverlay`.

## 3. Dokumentasi dan rekonsiliasi spec

- [x] 3.1 Perbarui dokumentasi live overlay agar menyebut BlazeFace-only, badge `NO FACE`/`FACE DETECTED`, dan pemeriksaan masker saat capture; verifikasi dokumen sesuai perilaku.
- [x] 3.2 Rekonsiliasi change `live-face-overlay` yang belum diarsipkan: perbarui requirement live atau tandai superseded agar tidak bertentangan; verifikasi `openspec validate`.

## 4. Verifikasi

- [x] 4.1 Jalankan `fvm flutter analyze` dan `fvm flutter test`; verifikasi seluruh suite lulus.
- [x] 4.2 Uji Linux dengan kamera fisik: box muncul, badge berubah, masker dicek saat capture, retry dan override berfungsi.
- [x] 4.3 Uji Windows dengan kamera UVC: preview tidak freeze saat wajah terlihat, box mengikuti wajah, dan gate capture tetap berjalan.
- [x] 4.4 Ukur performa live di Linux/Windows dan pastikan loop hanya menjalankan BlazeFace; verifikasi tidak ada inferensi masker di live log/benchmark.

## Workflow follow-up

- Arsipkan change setelah verifikasi Linux dan Windows selesai.
- Verifikasi spec `live-face-detection` dan `face-visibility-gate` hasil arsip.
