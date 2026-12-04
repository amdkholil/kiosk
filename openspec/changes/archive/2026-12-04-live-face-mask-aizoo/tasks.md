# Tasks

## 1. Model asset dan dokumentasi

- [x] 1.1 Unduh `face_mask_detection.tflite` dari repo AIZOO, simpan sebagai `assets/models/face_mask_detection.tflite`, catat SHA-256 dan ukuran; verifikasi file ada dan hash sesuai sumber.
- [x] 1.2 Daftarkan asset di `pubspec.yaml`; verifikasi `fvm flutter pub get` dan `fvm flutter analyze` berhasil.
- [x] 1.3 Tambahkan dokumentasi model (sumber, lisensi MIT, input 260x260, kelas `Mask`/`NoMask`, batasan tanpa `Mask Incorrect` dan tanpa landmark mata); verifikasi dokumen menyebut path asset yang benar.

## 2. Preprocessing dan anchor

- [x] 2.1 Implementasikan resize frame RGB ke 260x260 dan normalisasi `/255`; verifikasi dengan test ukuran output dan nilai piksel batas.
- [x] 2.2 Implementasikan generator anchor dengan konfigurasi feature map `33/17/9/5/3`, anchor size, dan ratio `1/0.62/0.42`; verifikasi jumlah anchor = 5972 dan nilai anchor pertama/terakhir.
- [x] 2.3 Implementasikan decode SSD dari output box + anchor ke koordinat ternormalisasi `0..1`; verifikasi dengan output sintetis dan clamping batas.

## 3. NMS dan runner

- [x] 3.1 Implementasikan single-class NMS dengan confidence dan IoU configurable; verifikasi box duplikat ter-suppress dan box berbeda tetap ada.
- [x] 3.2 Implementasikan `FaceMaskDetector` berbasis `tflite_flutter` yang memuat model, menjalankan inference, decode, dan NMS; verifikasi model dapat dimuat dan menghasilkan box/kelas pada sampel.
- [x] 3.3 Mapping `Mask` ke `lowerFaceVisibility 0.0` dan `NoMask` ke `1.0`; verifikasi test mapping dan confidence rendah.
- [x] 3.4 Pastikan runner tidak bergantung pada Flutter UI agar bisa dipanggil dari worker isolate; verifikasi test berjalan tanpa `WidgetsFlutterBinding`.

## 4. Test dan benchmark

- [x] 4.1 Tambahkan unit test untuk preprocessing, anchor, decode, NMS, dan mapping; verifikasi seluruh test baru lulus.
- [x] 4.2 Tambahkan benchmark/harness yang mengukur load, preprocessing, inference, decode+NMS, dan total per frame pada beberapa sampel; verifikasi harness menghasilkan laporan latency.
- [x] 4.3 Jalankan benchmark di Linux dan Windows dengan kamera/frame nyata; catat latency dan akurasi kualitatif pada wajah bermasker dan tidak.
- [x] 4.4 Bandingkan hasil dengan pipeline BlazeFace + EfficientNetB0 yang sekarang; verifikasi keputusan lanjut/tidak lanjut ke integrasi live overlay.
- [x] 4.5 Jalankan `fvm flutter analyze` dan `fvm flutter test`; verifikasi seluruh suite lulus.

## Workflow follow-up

- Jika benchmark layak, buat change lanjutan untuk mengganti pipeline live overlay dan memperbarui spec `live-face-overlay`.
- Arsipkan change ini setelah hasil benchmark dan keputusan integrasi dicatat.
