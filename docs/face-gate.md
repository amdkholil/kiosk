# Gate Visibilitas Wajah

Gate memastikan foto check-in menampilkan wajah yang jelas **sebelum** dikirim ke CRM. Gate ini bukan pengenalan identitas dan tidak memakai atribut topi/kacamata.

## Kriteria

| Kriteria | Lulus jika |
|---|---|
| Wajah | terdeteksi, cukup besar, keyakinan cukup |
| Mata | kedua mata terlihat (kontras area mata cukup) |
| Lower face | hidung dan mulut terlihat (model masker/lower-face) |

## Toleransi

- Hijab, peci, dan topi **tidak** diperiksa sebagai atribut; selama wajah terlihat, gate lulus.
- Kacamata (termasuk photochromic) **tidak** ditolak hanya karena kacamata; yang dinilai adalah visibilitas mata.
- Masker/cadar yang menutup hidung atau mulut ditolak.

## Keputusan

| Keputusan | Perilaku |
|---|---|
| `pass` | Foto dikirim ke CRM |
| `warn` | Peringatan; pengunjung dapat mencoba ulang atau petugas melakukan override |
| `fail` | Foto tidak dikirim; pengunjung diminta memperbaiki posisi/atribut |

Ambang `warn` ditentukan oleh `uncertain_band` (fraksi dari ambang utama). Semakin tinggi nilainya, semakin longgar.

## Multi-frame

Gate mengumpulkan beberapa frame dalam `validation_window_ms`:

- lulus jika rasio frame `pass` >= `pass_ratio`;
- gagal jika rasio frame `fail` >= `failRatio` (default 0.6);
- selain itu `warn`;
- frame terbaik dipilih berdasarkan skor dan ketajaman.

## Mode bayangan

`shadow_mode: true` membuat gate mencatat keputusan tanpa memblokir. Gunakan saat pilot untuk mengukur false reject/accept sebelum gate diaktifkan penuh.

Log mode bayangan berisi `nomor_visit`, keputusan, skor, dan umpan balik — **tanpa foto dan tanpa kredensial**.

## Model

- Deteksi wajah + landmark: `assets/models/face_detection_short_range.tflite` (MediaPipe BlazeFace).
- Post-processing: `BlazeFacePostProcessor` (anchor generation, decode, NMS).
- Visibilitas mata: heuristik landmark + kontras area mata.
- Model masker/lower-face belum disertakan. Selama belum ada, kriteria masker menghasilkan **peringatan** (bukan blokir), sehingga petugas dapat melanjutkan dengan override.

## Batasan yang diketahui

- Tanpa fine-tuning, akurasi visibilitas mata terbatas, terutama pada lensa photochromic gelap atau bayangan.
- Pemeriksaan masker belum diverifikasi model; masih berupa peringatan.
- Karena itu gate bersifat asistif: peringatan, coba ulang, dan override petugas tetap tersedia.
- Untuk meningkatkan akurasi, kumpulkan sampel dari pilot (dengan kebijakan privasi) untuk pelatihan di masa depan.
