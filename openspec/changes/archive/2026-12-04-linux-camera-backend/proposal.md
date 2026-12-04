# Proposal

## Why

Di Linux, kamera USB yang terpasang saat ini tidak pernah dipakai karena `bootstrap` selalu memilih kamera dan detektor demo untuk semua platform non-Windows. Akibatnya kiosk di PC Linux hanya menampilkan preview sintetis dan gate wajah tidak pernah menjalankan model TFLite sungguhan, meskipun perangkat kamera sudah tersedia.

## What Changes

- Menambahkan backend kamera Linux untuk kamera UVC/USB yang terpasang, dengan preview langsung dan capture JPEG.
- Memakai `camera_index` untuk memilih kamera USB berdasarkan urutan perangkat, serta `camera_width`/`camera_height` sebagai target pemilihan mode kamera.
- Menjalankan detektor wajah TFLite yang sudah ada di Linux dengan menyertakan `libtensorflowlite_c-linux.so` di bundle.
- Menyatukan backend kamera Windows dan Linux pada `flutter_ffi_uvc` (UVC), sementara TFLite tetap dipakai di kedua platform.
- Mempertahankan `KIOSK_DEMO=true` sebagai cara memaksa kamera dan detektor demo di platform mana pun.
- Menambahkan dokumentasi izin akses kamera Linux (udev) dan batasan backend.
- Tidak mengubah kontrak CRM, state machine kiosk, gate visibilitas, atau installer Windows.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

- `kiosk-runtime`: pemilihan layanan kamera/detektor dan inisialisasi kamera berubah untuk Linux; Linux memakai kamera UVC asli dan TFLite, Windows tetap seperti sekarang, dan mode demo tetap tersedia.

## Impact

- **Code**: `lib/bootstrap.dart`, service kamera Linux baru, pemilihan mode kamera, dan konversi frame ke grayscale.
- **Dependencies**: `flutter_ffi_uvc` untuk kamera UVC di Windows dan Linux; `camera`/`camera_windows` tidak lagi dipakai.
- **Native**: `blobs/libtensorflowlite_c-linux.so` dan aturan install di `linux/CMakeLists.txt`; DLL Windows tidak berubah.
- **Platform**: Linux x64 dan Windows x64 memakai kamera UVC.
- **Config**: `camera_index`, `camera_width`, dan `camera_height` mendapat arti nyata di Linux; tidak ada field baru.
- **Docs**: `docs/linux-demo.md`, `docs/config.md`, dan `blobs/README.md`.
- **CI**: build Windows harus tetap lulus; build Linux diverifikasi lokal.
- **Risks**: izin udev/USB, bandwidth USB, pemilihan mode kamera, kompatibilitas library TFLite Linux, dan penambahan plugin native pada build Windows.
