# Design

## Context

Lihat `proposal.md`. Kondisi saat ini:

- `FaceMonitor` menjalankan BlazeFace + EfficientNetB0 setiap ~333 ms.
- `FaceObservation` sudah membawa `box`.
- `CaptureFlow` sudah menjalankan BlazeFace + mask classifier sekali saat capture.
- `ValidationOverlay` sudah menampilkan **Try Again** dan **Continue (Override)** untuk keputusan `warn`.
- `GateDecision.fail` hanya menampilkan **Try Again**.

## Goals / Non-Goals

**Goals:**

- Live overlay hanya memakai satu model ringan dan menampilkan box tanpa freeze.
- Masker hanya dicek saat capture.
- Masker yang terdeteksi tetap dapat di-override, sementara wajah/mata gagal tetap memblokir.

**Non-Goals:**

- Mengubah model BlazeFace atau model masker.
- Menambah deteksi masker live.
- Mengubah endpoint atau alur CRM.
- Menggunakan AIZOO dari spike `live-face-mask-aizoo`.

## Decisions

### D1. Live monitor hanya memakai BlazeFace

`FaceMonitor` berhenti memanggil `LowerFaceClassifier`. Setelah `detector.detect(gray)` menghasilkan `observation.box`, monitor langsung mem-publish state berisi box dan status. Tidak ada `toRgb`, crop, resize 224, atau EfficientNet inference di loop live.

Alternatif: memindahkan dua model ke worker isolate. Ditolak untuk perubahan ini karena lebih besar; BlazeFace-only sudah cukup untuk box dan feedback wajah.

### D2. Status live disederhanakan

Status live menjadi:

- `NO FACE` — tidak ada wajah.
- `FACE DETECTED` — wajah terdeteksi.

Label `FACE OK`/`FACE COVERED` dihapus dari live karena tanpa model masker keduanya menyesatkan. Status mata dan masker dinilai di capture gate.

### D3. Masker menjadi warning yang dapat di-override

Mapping `Mask On` diubah dari `0.0` menjadi `0.3`, sama seperti `Mask Incorrect`. Efeknya:

- `FaceVisibilityPolicy` menghasilkan `warn` bila masker adalah satu-satunya masalah;
- `ValidationOverlay` menampilkan **Try Again** dan **Continue (Override)**;
- bila wajah atau mata juga gagal, keputusan tetap `fail` dan override tidak muncul.

Alternatif: menambah override khusus untuk `fail` lower face. Ditolak karena mengubah state machine/UI lebih banyak, sementara mapping warning sudah menghasilkan perilaku yang diinginkan.

### D4. Capture gate tidak berubah selain mapping masker

`CaptureFlow`, `KioskCubit.submitCapture`, `overrideAndSubmit`, dan `retryCapture` tetap. Hanya mapping label masker yang berubah dan status live yang disederhanakan.

### D5. Rekonsiliasi dengan change `live-face-overlay`

Change `live-face-overlay` belum diarsipkan dan masih memuat requirement live berbasis dua model. Setelah implementasi ini, requirement tersebut harus disesuaikan atau change lama diarsipkan sebagai superseded agar spec utama tidak memuat perilaku yang sudah tidak berlaku.

### D6. Letterbox dan pemilihan wajah terbesar

Frame non-persegi di-letterbox ke input persegi tanpa mengubah rasio wajah. Sebelumnya frame 16:9/4:3 diregangkan ke `128x128`, sehingga wajah terdistorsi dan box bisa meleset. Box dan keypoint dipetakan kembali ke koordinat frame asli setelah inferensi.

Jika ada beberapa kandidat wajah, pilih wajah dengan area terbesar, bukan skor tertinggi, agar wajah di latar belakang tidak mengambil alih box kiosk.

Analisis live memakai frame yang sudah ditransformasi sesuai `previewTransform` UVC, sehingga box tidak perlu dibalik lagi di UI.

## Risks / Trade-offs

- **Masker tidak terlihat saat live** → tampilkan `FACE DETECTED` saja, jangan klaim `FACE OK`; masker dijelaskan lewat gate capture.
- **Masker menjadi warning** → petugas dapat meng-override; ini disengaja. Wajah/mata tetap fail.
- **Mask classifier tetap berat saat capture** → hanya sekali per aksi; overlay validasi menutupi proses.
- **Badge berubah** → perlu update widget test/golden yang masih memakai `FACE OK`/`FACE COVERED`.
- **Spec lama live-face-overlay** → rekonsiliasi wajib sebelum arsip.

## Migration Plan

1. Ubah `FaceMonitor` agar tidak memanggil mask classifier dan publish box/status baru.
2. Ubah label/status live dan painter box.
3. Ubah mapping `Mask On` menjadi warning.
4. Perbarui test dan golden terkait.
5. Jalankan analyze/test dan uji Linux/Windows.
6. Rekonsiliasi change `live-face-overlay`.

Rollback: kembalikan `FaceMonitor` ke pipeline dua model dan mapping `Mask On` ke 0.0; tidak ada perubahan API CRM.
