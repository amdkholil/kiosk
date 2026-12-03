# Design

## Context

Lihat `proposal.md` untuk motivasi. Kondisi yang membentuk desain:

- `lib/bootstrap.dart` memilih service dengan `useDemoServices = !Platform.isWindows || KIOSK_DEMO`, sehingga Linux selalu memakai `DemoCameraService` dan `DemoFaceDetector`.
- `WindowsCameraService` memakai `camera` + `camera_windows`: `availableCameras()`, `CameraController`, `takePicture()`, lalu decode JPEG ke grayscale.
- `TfliteFaceDetector` sudah ada dan memakai `tflite_flutter`; di Linux library native `libtensorflowlite_c-linux.so` belum disertakan. Repo baru memiliki DLL Windows.
- Kamera yang terpasang di PC Linux terdeteksi sebagai perangkat UVC/USB (`/dev/video0..3`, dua kamera USB).
- Proyek memakai Flutter 3.32.8 / Dart 3.8.1.
- Perubahan `kiosk-ui-redesign` masih berjalan dan dapat menyentuh `bootstrap.dart`/`pubspec.yaml`; implementasi kamera harus di-merge dengan perubahan itu, bukan menimpa struktur `features/` yang baru.

## Goals / Non-Goals

**Goals:**

- Kamera UVC Linux menghasilkan preview dan JPEG capture nyata.
- Gate wajah di Linux memakai TFLite yang sama dengan Windows.
- Windows tetap memakai backend yang sekarang dan tidak berubah perilakunya.
- `KIOSK_DEMO=true` tetap menjadi jalan pintas ke kamera/detektor demo.
- Kegagalan kamera atau library tidak membuat aplikasi crash.

**Non-Goals:**

- macOS dan platform selain Windows/Linux.
- Beberapa kamera aktif bersamaan dalam satu sesi kiosk.
- Video recording, kontrol exposure/focus, atau kalibrasi kamera.
- Mengubah threshold gate, alur check-in, CRM, atau UI kiosk.
- Menambahkan pemilih kamera di UI.

## Decisions

### D1. Backend kamera Linux memakai `flutter_ffi_uvc`

Gunakan `flutter_ffi_uvc` 1.3.0 untuk Linux. Paket ini mendukung Dart `>=3.8.1` dan Flutter `>=3.32.0`, menyediakan preview melalui `Texture`, JPEG capture, raw RGBA frame, dan kontrol kamera UVC.

**Alternatif:**

- `camera_desktop` — backend GStreamer/V4L2 yang rapi, tetapi seluruh versinya membutuhkan Dart `^3.11.0`, tidak kompatibel dengan Flutter 3.32.8.
- `camera_linux` — paket lama (2023), fokus capture, bukan preview kiosk.
- V4L2 langsung via FFI — kontrol penuh, tetapi biaya implementasi dan pemeliharaan besar.
- Subprocess `ffmpeg` — capture mudah, tetapi preview Flutter dan lifecycle kamera menjadi rumit.

### D2. Pisahkan service Linux, jangan ganti backend Windows

`LinuxCameraService` mengimplementasikan `CameraService` yang sudah ada. Windows tetap memakai `WindowsCameraService` dan `camera_windows`. Pemilihan dilakukan di composition root:

```text
KIOSK_DEMO=true?
  ya  -> DemoCameraService + DemoFaceDetector
  tidak
    Windows -> WindowsCameraService + TfliteFaceDetector
    Linux   -> LinuxCameraService + TfliteFaceDetector
    lain    -> DemoCameraService + DemoFaceDetector
```

**Konsekuensi:** `flutter_ffi_uvc` tetap dibangun di Windows karena dependency Flutter tidak per-platform. CI Windows harus memverifikasi build, meskipun service tersebut tidak dipakai di Windows.

### D3. `camera_index` memilih urutan perangkat UVC

Di Linux, `camera_index` dipakai sebagai indeks pada hasil enumerasi `listUsbDevices()`, bukan nomor `/dev/videoN`. Jika indeks melebihi jumlah perangkat, pilih perangkat terakhir. Ini menjaga arti yang sama dengan Windows: urutan kamera yang tersedia, bukan path device.

### D4. `camera_width` dan `camera_height` menjadi target mode

Backend Linux memilih mode yang paling mendekati target, mengutamakan MJPEG, lalu mencoba kandidat berikutnya bila mode pertama gagal mengalirkan frame. `startPreviewAuto()` dipakai sebagai loop fallback; kandidat diurutkan berdasarkan target resolusi dan preferensi kualitas.

### D5. Capture memakai satu JPEG yang sama untuk upload dan gate

`takePicture(quality: 90)` menghasilkan JPEG untuk CRM. JPEG yang sama didecode ke grayscale memakai helper yang setara dengan `WindowsCameraService._decodeGray`. Dengan begitu, foto yang dikirim dan foto yang dievaluasi gate identik.

**Alternatif:** memakai `copyLatestFrame()` RGBA untuk gate agar tidak perlu decode JPEG. Ini bisa menjadi optimasi berikutnya, tetapi dua sumber frame berisiko berbeda momen.

### D6. Runtime TFLite Linux memakai library C prebuilt v2.17.1

Tambahkan `blobs/libtensorflowlite_c-linux.so` (Linux x86_64) dari rilis `tphakala/tflite_c` v2.17.1, sama dengan asal DLL Windows. Catat SHA-256 di `blobs/README.md`, lalu tambahkan aturan install di `linux/CMakeLists.txt` agar library masuk ke `bundle/blobs/`.

`TfliteFaceDetector` tidak perlu diubah; ia sudah memuat model dari asset `face_detector_model_path`.

### D7. Izin USB lewat udev rule

`flutter_ffi_uvc` membuka node `/dev/bus/usb`, sehingga user kiosk memerlukan izin baca-tulis. Sediakan dokumentasi dan skrip pembantu yang menampilkan aturan udev berdasarkan vendor/product ID kamera. Skrip tidak menjalankan `sudo` otomatis; operator menjalankan perintah yang ditampilkan.

**Alternatif:** menjalankan aplikasi sebagai root — ditolak karena risiko keamanan.

### D8. Demo mode tetap menjadi override eksplisit

`KIOSK_DEMO=true` tetap memaksa kamera dan detektor demo di semua platform. Tidak ada field config baru; mode demo adalah alat pengujian, bukan perilaku produksi.

## Risks / Trade-offs

- **Izin USB ditolak** → pesan error jelas, aplikasi tetap berjalan, dan dokumentasi udev disediakan.
- **Mode kamera tidak stabil** → fallback kandidat mode, preferensi MJPEG, dan status error bila semua gagal.
- **Bandwidth USB** → `startPreviewAuto` memilih mode yang benar-benar mengalir; dua kamera pada hub yang sama dapat saling berebut.
- **Library TFLite Linux tidak kompatibel** → pin versi v2.17.1 x86_64, catat checksum, dan uji load model sebelum inferensi.
- **Plugin baru memengaruhi build Windows** → jaga `camera_windows` tetap terpasang, verifikasi `flutter build windows` di CI.
- **Urutan kamera berubah saat perangkat dicolok ulang** → dokumentasikan bahwa `camera_index` mengikuti enumerasi, bukan path tetap.
- **Konflik dengan `kiosk-ui-redesign`** → implementasi setelah perubahan itu stabil atau merge `bootstrap.dart` secara manual.

## Migration Plan

1. Tambahkan dependency dan library TFLite Linux, lalu pastikan build Linux dan Windows tetap berjalan.
2. Tambahkan `LinuxCameraService` dan pemilihan backend; uji dengan `KIOSK_DEMO` tidak aktif.
3. Tambahkan aturan udev/dokumentasi; uji preview dan capture pada kamera fisik.
4. Uji gate TFLite dan alur scan sampai check-in.
5. Rollback cepat: jalankan dengan `KIOSK_DEMO=true` atau kembalikan pemilihan backend ke demo.

## Open Questions

- Kamera fisik mana yang ingin dipakai sebagai default (`camera_index` 0 atau 1/2 pada enumerasi UVC)? Ini bisa ditentukan saat uji perangkat dan diatur lewat config, tanpa mengubah desain.
