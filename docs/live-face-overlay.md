# Live Face Overlay

Layar verifikasi menampilkan bounding box wajah dan status deteksi live.
Analisis live memakai **BlazeFace saja** dan berjalan maksimal **3 FPS**; frame
lama dibuang dan inferensi tidak ditumpuk.

## Status

| Badge | Arti |
|---|---|
| `FACE DETECTED` | wajah terdeteksi; box digambar mengikuti wajah |
| `NO FACE` | wajah tidak terdeteksi |

Masker **tidak** dinilai di loop live. Pemeriksaan masker dilakukan sekali saat
pengunjung menekan Check In atau Check Out melalui capture gate.

## Alur capture

```text
tombol Check In/Check Out
  -> ambil foto
  -> BlazeFace + mask classifier
  -> gate:
       pass  -> kirim ke CRM
       warn  -> Try Again / Continue (Override)
       fail  -> Try Again
```

Masker yang terdeteksi menjadi peringatan yang dapat di-override petugas.
Wajah tidak terdeteksi atau mata tidak terlihat tetap memblokir upload.

## Model

Live overlay memakai:

```text
assets/models/face_detection_short_range.tflite
```

- Sumber: MediaPipe BlazeFace short-range
- Lisensi: Apache-2.0
- Input: `[1, 128, 128, 3]` float32
- Output: box wajah, confidence, 6 keypoint

Model masker `assets/models/face_mask.tflite` hanya dipakai capture gate.

## Keterbatasan

- Status masker tidak terlihat saat live; baru diketahui setelah capture.
- Akurasi masker bergantung pada data latih dan kondisi cahaya; validasi di
  lokasi kiosk.
- Box wajah dapat hilang saat wajah sangat kecil, blur, atau tertutup berat.
- Di Linux, preview dimirror; bounding box dikoreksi di UI. Di Windows preview
  tidak dimirror.
