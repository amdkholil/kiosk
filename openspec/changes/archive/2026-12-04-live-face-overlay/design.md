# Design

## Context

Lihat `proposal.md` untuk motivasi. Kondisi teknis saat ini:

- Linux sudah memakai `flutter_ffi_uvc` untuk preview dan capture (`LinuxCameraService`).
- Windows masih memakai `camera` + `camera_windows`; `camera_windows` tidak mendukung image streaming.
- `flutter_ffi_uvc` mendukung Windows x64 (Media Foundation) dan Linux (V4L2/libusb), termasuk `copyLatestFrame()`.
- `BlazeFacePostProcessor` sudah menghasilkan `NormalizedBox`, tetapi `FaceObservation` membuang box.
- `FaceVisibilityPolicy` sudah menerima `lowerFaceVisibility`, tetapi detektor mengisinya `null`.
- Model masker yang dipilih: `face_mask_fp16.tflite` (EfficientNetB0, 224x224 RGB, 3 kelas, ±8,4 MB, MIT, SHA-256 `4476f50b0c79adfa76f380a4c2b64b0793684522fd65e61c283ddc7d7a9d6af7`).

Perubahan ini bergantung pada `linux-camera-backend`; implementasi Windows sebaiknya dilakukan setelah backend Linux stabil.

## Goals / Non-Goals

**Goals:**

- Satu sumber frame UVC untuk Linux dan Windows.
- Analisis wajah live 3 FPS memakai frame terbaru.
- Badge `FACE OK` / `FACE COVERED` / `NO FACE` dan bounding box.
- Masker/lower-face memakai model nyata, bukan `null`.
- Capture gate tetap menjadi keputusan final.

**Non-Goals:**

- Mengubah endpoint CRM atau alur check-in/check-out.
- Menambah kontrol kamera (zoom/exposure) atau perekaman video.
- Menjamin akurasi masker pada semua kondisi cahaya; perlu validasi pilot.
- Menambah UI pemilih kamera.

## Decisions

### D1. Satu backend UVC untuk Linux dan Windows

Gunakan `flutter_ffi_uvc` di kedua platform. `WindowsCameraService` dan dependency `camera`/`camera_windows` dihapus setelah migrasi stabil; `LinuxCameraService` digeneralisasi menjadi `UvcCameraService` (nama akhir dapat menyesuaikan struktur `features/camera`).

**Alasan:** `camera_windows` tidak menyediakan frame stream; dua backend tidak bisa membuka kamera yang sama secara bersamaan. **Alternatif:** mempertahankan `camera_windows` dan membuat overlay hanya Linux — ditolak karena scope pengguna Linux+Windows.

### D2. Frame source di `CameraService`

Tambahkan akses frame terbaru ke `CameraService`, misalnya `CameraFrame? latestFrame()` atau `Stream<CameraFrame>`. `UvcCameraService` memakai `UvcCamera.copyLatestFrame()` dan mengubah RGBA menjadi:

- grayscale untuk BlazeFace,
- RGB untuk classifier masker.

Frame tidak boleh diantrekan; pemanggil selalu meminta frame terbaru.

### D3. Box wajah di `FaceObservation`

Tambahkan `NormalizedBox? box` ke `FaceObservation` dan isi dari `DetectedFace.box`. Detektor tetap mengembalikan keypoint dan kontras mata seperti sekarang.

### D4. Mask classifier

Model `face_mask.tflite` disimpan di `assets/models/` dan didaftarkan di pubspec. Pipeline:

```text
face box (dari BlazeFace)
   -> crop dengan margin ~20%
   -> resize 224x224 RGB
   -> EfficientNetB0 mask classifier
   -> Mask On / Mask Incorrect / No Mask + confidence
```

Mapping ke gate:

| Kelas | `lowerFaceVisibility` | Gate |
|---|---:|---|
| `Mask On` | 0.0 | fail |
| `Mask Incorrect` | 0.3 | warn |
| `No Mask` | 1.0 | pass |

Jika confidence < ambang minimum, `lowerFaceVisibility = null` agar gate memberi peringatan bahwa pemeriksaan masker tidak tersedia.

### D5. FaceMonitor 3 FPS

`FaceMonitor` berjalan selama layar verifikasi aktif:

- timer 333 ms (maksimal 3 FPS),
- ambil frame terbaru,
- lewati tick jika inferensi sebelumnya belum selesai,
- jalankan BlazeFace + mask classifier,
- publish `LiveFaceState` berisi status, box, dan observasi terbaru,
- berhenti saat idle/modal/keluar layar.

**Performa:** mulai di main isolate dengan pengukuran; jika frame drop/UI tersendat, pindahkan inferensi ke isolate dengan interpreter terpisah.

### D6. Status badge dan bounding box

Badge kanan atas menggantikan `FACE CHECK`:

| Kondisi | Badge | Warna |
|---|---|---|
| Tidak ada wajah | `NO FACE` | merah/abu |
| Wajah ada, gate capture tidak pass | `FACE COVERED` | amber/merah |
| Wajah + mata + no mask | `FACE OK` | hijau |

Bounding box digambar dengan `CustomPaint` di dalam area preview. Koordinat ternormalisasi dipetakan ke rect preview dengan koreksi `BoxFit.cover` dan mirroring kamera.

### D7. Overlay informatif, gate capture tetap final

Overlay live tidak mengirim data ke CRM, tidak menyimpan foto, dan tidak memblokir aksi. Saat Check In/Out, capture tetap menjalankan gate penuh dan hasil gate itulah yang menentukan pengiriman.

## Risks / Trade-offs

- **Migrasi Windows** → `flutter_ffi_uvc` berbeda dari `camera_windows`; perlu uji enumerasi, preview, capture, dan installer Windows.
- **Dua model per frame** → 3 FPS mungkin masih berat di CPU lemah; perlu profiling dan opsi isolate.
- **FP16 TFLite** → perlu verifikasi dukungan CPU Windows/Linux; jika bermasalah, gunakan model int8/float32.
- **Akurasi masker** → model dari dataset tertentu; validasi dengan kondisi kiosk nyata.
- **Alignment box** → crop/mirror preview dapat membuat box bergeser; perlu golden/widget test.
- **Keyakinan rendah** → fallback ke `null`/warning, bukan menolak otomatis.
- **Privasi** → frame live tidak boleh disimpan atau masuk log.

## Migration Plan

1. Migrasikan Windows ke `flutter_ffi_uvc`, pertahankan perilaku capture/gate.
2. Tambahkan model masker dan classifier; verifikasi mapping.
3. Tambahkan box ke `FaceObservation` dan sumber frame terbaru.
4. Implementasikan `FaceMonitor` 3 FPS dan overlay UI.
5. Uji Linux dan Windows; ukur CPU/FPS.
6. Rollback: nonaktifkan `FaceMonitor`/overlay dan kembali ke badge statis tanpa mengubah alur capture.

## Open Questions

Tidak ada yang menghalangi desain; akurasi dan performa model akan divalidasi saat implementasi.
