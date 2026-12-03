# Live Face Overlay

Layar verifikasi menampilkan status wajah live dan bounding box di atas preview
kamera. Analisis memakai frame terbaru maksimal **3 FPS**; frame lama dibuang
dan inferensi tidak ditumpuk.

## Status

| Badge | Arti |
|---|---|
| `FACE OK` | wajah, mata, dan lower face terlihat |
| `FACE COVERED` | wajah terdeteksi tetapi mata/lower face tertutup (termasuk masker) |
| `NO FACE` | wajah tidak terdeteksi |

Overlay hanya informatif. Keputusan check-in/check-out tetap memakai gate
capture dan tidak mengirim data dari analisis live.

## Model

Model masker/lower-face:

```text
assets/models/face_mask.tflite
```

- Sumber: [`rajneeshbabu/face-mask-detector`](https://github.com/rajneeshbabu/face-mask-detector) (`models/face_mask_fp16.tflite`)
- Arsitektur: EfficientNetB0, input 224x224 RGB
- Kelas: `Mask On`, `Mask Incorrect`, `No Mask`
- Lisensi: MIT
- SHA-256: `4476f50b0c79adfa76f380a4c2b64b0793684522fd65e61c283ddc7d7a9d6af7`

Mapping ke gate:

| Kelas | `lowerFaceVisibility` |
|---|---:|
| `Mask On` | 0.0 (gagal) |
| `Mask Incorrect` | 0.3 (peringatan) |
| `No Mask` | 1.0 (lulus) |

Keyakinan model di bawah `0.6` dianggap tidak tersedia; gate memberi
peringatan dan petugas dapat melanjutkan.

## Mengganti model

1. Ganti `assets/models/face_mask.tflite` dengan model TFLite 3 kelas.
2. Pastikan urutan kelas tetap `Mask On`, `Mask Incorrect`, `No Mask`; jika
   berbeda, sesuaikan mapping di `lib/features/face/data/tflite_lower_face_classifier.dart`.
3. Perbarui SHA-256 dan sumber di dokumen ini.
4. Uji ulang `flutter test` dan uji kamera di Linux/Windows.

## Keterbatasan

- Akurasi bergantung pada data latih dan kondisi cahaya; validasi di lokasi kiosk.
- Model hanya memeriksa crop wajah; penutup wajah yang tidak terdeteksi sebagai
  masker dapat terbaca sebagai `No Mask`.
- Analisis live memakai CPU; jika frame drop, turunkan FPS atau pindahkan
  inferensi ke isolate terpisah.
- Di Linux, preview dimirror; bounding box dikoreksi di UI. Di Windows preview
  tidak dimirror.
