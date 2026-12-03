# Design

## Context

Lihat `proposal.md` untuk motivasi. Alur saat ini:

- `KioskPhase.checkoutReady` menerima `checkoutRequested` lalu langsung masuk `submitting`.
- `KioskCubit.requestCheckout()` langsung memanggil `_submitCheckout()` dengan `photoData` lama.
- `KioskShell` hanya memasang `_AutoCapture` pada fase `capturing` (check-in).
- `VisitorDetail.photoData` memakai fallback `photo_data ?? photo`, sehingga path `photo` dapat terkirim sebagai `photo_data`.

## Goals / Non-Goals

**Goals:**

- Check Out mengambil satu foto baru dan menjalankan gate yang sama dengan Check In.
- Hasil gate `pass` mengirim foto baru; `warn` menyediakan retry/override; `fail` memblokir upload.
- Payload checkout memakai `photo_data` base64 baru, `checkin_at` lama, `checkout_at` baru.
- Kegagalan gate checkout kembali ke layar Check Out.

**Non-Goals:**

- Mengubah endpoint CRM atau field form.
- Mengubah threshold gate atau model wajah.
- Mengubah alur check-in.
- Menambah pemilih kamera atau capture manual.

## Decisions

### D1. Fase checkout terpisah

Tambahkan `KioskPhase.checkoutCapturing` dan `KioskPhase.checkoutValidating`. Event yang sudah ada (`captureCompleted`, `validationPassed`, `validationWarned`, `validationFailed`, `overrideRequested`, `captureFailed`) dipakai ulang dengan transisi khusus:

```text
checkoutReady --checkoutRequested--> checkoutCapturing
checkoutCapturing --captureCompleted--> checkoutValidating
checkoutValidating --validationPassed--> submitting
checkoutValidating --validationWarned--> checkoutValidating
checkoutValidating --validationFailed--> checkoutReady
checkoutValidating --overrideRequested--> submitting
```

**Alasan:** kegagalan gate checkout harus kembali ke Check Out, bukan Check In. Fase terpisah menjaga state machine tetap eksplisit.

### D2. Cubit membedakan aksi berdasarkan fase

`submitCapture` menentukan aksi dari fase saat capture selesai:

- `capturing` → check-in
- `checkoutCapturing` → checkout

Setelah gate lulus/override, panggil `_submitCheckin(photo)` atau `_submitCheckout(photo)`. `_submitCheckout` sekarang menerima foto baru dan memakai `checkin_at` lama.

`overrideAndSubmit` dan `retryCapture` juga harus mengenali `checkoutValidating`. Mode bayangan tetap mencatat keputusan dan melanjutkan submit untuk kedua aksi.

### D3. Shell menampilkan capture/validasi checkout

`KioskShell` memperlakukan `checkoutCapturing` seperti `capturing` (memasang `_AutoCapture`) dan `checkoutValidating` seperti `validating` (menampilkan `ValidationOverlay`). Label aksi tetap `Check Out`; tombol utama disembunyikan selama capture/validasi.

### D4. `photo` bukan `photo_data`

`VisitorDetail.photoData` hanya diisi dari `photo_data` (base64). Field `photo` (path file) tidak boleh dipakai sebagai `photo_data`. Checkout memakai foto baru, sehingga tidak lagi bergantung pada foto lama.

### D5. Test

Tambah/ubah test untuk:

- transisi state machine checkout;
- checkout memicu capture, bukan langsung PUT;
- gate pass mengirim foto baru dan `checkin_at` lama;
- gate fail/warn pada checkout kembali ke Check Out dan tidak mengirim status;
- override checkout mengirim foto baru;
- shell menampilkan capture/overlay checkout;
- `VisitorDetail` tidak memakai path `photo` sebagai `photoData`.

## Risks / Trade-offs

- **Checkout jadi lebih lambat** → capture + gate menambah ~350 ms dan waktu inferensi; ini konsekuensi bukti foto baru.
- **Gate warning pada checkout** → pengunjung/petugas harus retry atau override; UI sudah menyediakan keduanya.
- **Kamera tidak siap** → checkout menampilkan error dan tidak mengirim status; operator dapat retry.
- **Banyak switch fase** → semua `switch (KioskPhase)` harus diperbarui agar analyzer menangkap kasus baru.
- **Shadow mode** → keputusan tetap dicatat; submit tetap berjalan seperti check-in.

## Migration Plan

1. Tambahkan fase dan transisi state machine.
2. Ubah cubit dan payload checkout.
3. Ubah shell/overlay.
4. Hapus fallback `photo` dan tambahkan test regresi.
5. Jalankan analyze/test dan uji checkout dengan kamera fisik.

## Open Questions

Tidak ada.
