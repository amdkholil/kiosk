# Design

## Context

Lihat `proposal.md`. Live overlay Windows saat ini memakai BlazeFace + EfficientNetB0, dan inferensi masker memblokir UI thread. Model AIZOO face-mask menawarkan satu inference untuk box + status masker.

Model kandidat:

- Sumber: `AIZOOTech/FaceMaskDetection`
- Lisensi: MIT
- Input: `260x260x3`, float32, normalisasi `0..1` (`/255`)
- Keluaran: bounding box ter-normalisasi dan probabilitas kelas
- Kelas: `0 = Mask`, `1 = NoMask`
- Ukuran TFLite: ±4 MB
- Anchor: 5 feature map (`33, 17, 9, 5, 3`), 4 anchor per lokasi, total 5972 anchor

## Goals / Non-Goals

**Goals:**

- Membuktikan model AIZOO dapat dimuat dan dijalankan lewat `tflite_flutter` di Dart.
- Menyediakan decoder anchor + NMS yang benar dan teruji.
- Mengukur latency inference dan preprocessing di Linux/Windows.
- Menyediakan API runner yang bisa dipanggil dari main isolate sekarang dan worker isolate nanti.

**Non-Goals:**

- Mengganti `FaceMonitor` atau UI live pada tahap ini.
- Mengubah gate capture, threshold gate, atau alur check-in/check-out.
- Menambah dukungan tiga kelas `Mask Incorrect`.
- Menjalankan inferensi di worker isolate pada tahap prototipe; itu bagian integrasi berikutnya.

## Decisions

### D1. Model dan preprocessing

Gunakan `face_mask_detection.tflite` dari AIZOO, input `260x260`, normalisasi `pixel / 255.0`. Frame sumber di-resize ke 260x260; koordinat box keluaran dikembalikan dalam bentuk ternormalisasi agar bisa dipetakan ke preview.

Alternatif: memakai model YOLO face-mask. Ditolak untuk spike karena input 640 dan decoding/NMS lebih berat, serta lisensi YOLOv8/v11 AGPL.

### D2. Anchor generation dan decode di Dart

Port konfigurasi anchor dari repo AIZOO:

```text
feature maps : 33x33, 17x17, 9x9, 5x5, 3x3
anchor sizes : [0.04,0.056], [0.08,0.11], [0.16,0.22],
               [0.32,0.45], [0.64,0.72]
ratios       : [1, 0.62, 0.42] per feature map
```

Decode mengikuti format SSD: pusat anchor + offset prediksi, lalu skala ke koordinat `0..1`. Anchor dihitung sekali saat model dimuat, bukan setiap frame.

Alternatif: memakai library pihak ketiga. Ditolak karena konfigurasi anchor spesifik model dan lebih mudah diverifikasi lewat unit test.

### D3. NMS single-class

Karena model hanya dua kelas dan output box bersifat mutually exclusive, gunakan single-class NMS berdasarkan skor maksimum tiap anchor. Parameter awal: confidence `0.5`, IoU `0.4`. Nilai ini dibuat configurable agar bisa disesuaikan setelah benchmark.

Alternatif: NMS per kelas. Tidak perlu untuk model dua kelas dengan box yang saling menutupi.

### D4. API runner

Runner baru bersifat murni Dart dan tidak bergantung pada Flutter UI:

```text
FaceMaskDetector.detectRgb(rgb, width, height)
  -> FaceMaskDetection(box, confidence, maskLabel)
```

Dengan begitu runner bisa dipanggil dari main isolate untuk test, lalu dipindahkan ke worker isolate tanpa mengubah decoder.

### D5. Mapping ke lower-face

| Kelas model | `lowerFaceVisibility` |
|---|---:|
| `Mask` | 0.0 |
| `NoMask` | 1.0 |

`Mask Incorrect` tidak tersedia. Untuk sementara, semua masker dianggap tertutup; integrasi nanti memutuskan apakah perlu model tiga kelas atau classifier tambahan.

### D6. Benchmark terpisah dari UI

Benchmark mengukur:

- waktu load model;
- waktu preprocessing (resize + normalisasi);
- waktu inference;
- waktu decode + NMS;
- total per frame;
- hasil pada beberapa sampel wajah bermasker dan tidak.

Hasil benchmark menjadi dasar keputusan integrasi ke `FaceMonitor`. Benchmark tidak mengubah alur aplikasi.

## Risks / Trade-offs

- **Akurasi model lama** → validasi dengan foto nyata di lokasi; jangan langsung mengganti gate produksi.
- **Decode/NMS salah** → unit test dengan anchor dan output sintetis, lalu verifikasi visual pada sampel.
- **Hanya dua kelas** → `Mask Incorrect` tidak terdeteksi; dokumentasikan dan putuskan setelah spike.
- **Tanpa landmark mata** → live badge tidak bisa menilai mata; gate capture tetap memakai BlazeFace.
- **Latency di Windows** → ukur di perangkat target; jika masih berat, integrasi wajib memakai worker isolate.
- **Model TFLite lama** → verifikasi kompatibilitas operator dengan `tflite_flutter` di Linux dan Windows.

## Migration Plan

1. Tambahkan asset dan dokumentasi model.
2. Implementasikan anchor/decode/NMS dan runner.
3. Tambahkan unit test.
4. Jalankan benchmark di Linux dan Windows.
5. Laporkan latency/akurasi, lalu putuskan apakah lanjut ke integrasi live overlay.

Rollback: hapus asset dan runner baru; belum ada perubahan UI atau gate, sehingga tidak ada perilaku produksi yang perlu dipulihkan.

## Benchmark Results

Benchmark memakai frame sintetis 640x480 dan sample foto nyata dari repo AIZOO.

| Platform | AIZOO total | Pipeline lama total | Face | Mask |
|---|---:|---:|---:|---:|
| Linux | ~128-152 ms | ~131-139 ms | ~30 ms | ~101-109 ms |
| Windows CI | **126 ms** | **161 ms** | **31 ms** | **129 ms** |

Sample foto 464x330 pada Windows: 142 ms, 1 deteksi `maskOn` confidence 0.886.

Keputusan:

- AIZOO sekitar 20-25% lebih cepat dari pipeline lama di Windows.
- Namun 126 ms per frame masih terlalu berat untuk dijalankan di UI thread pada target 3 FPS yang halus.
- Jangan mengganti live overlay hanya dengan AIZOO tanpa worker isolate.
- Langkah berikutnya: integrasi worker isolate; AIZOO dapat dipertimbangkan sebagai model live setelah itu.
