# Proposal

## Why

Check Out saat ini langsung mengirim status `out` tanpa mengambil foto baru, memakai foto lama atau path `photo` dari CRM. Akibatnya checkout tidak punya bukti foto baru, dan payload `photo_data` bisa berisi path file yang bukan base64 sehingga CRM menolak permintaan. Checkout seharusnya mengambil foto baru dan memvalidasi wajah seperti check-in.

## What Changes

- Check Out memicu capture otomatis setelah ~350 ms, bukan langsung submit.
- Foto checkout melewati gate visibilitas wajah yang sama; hasil `warn` tetap menyediakan retry/override, hasil `fail` memblokir upload.
- Payload checkout memakai base64 foto baru, `checkin_at` lama, dan `checkout_at` waktu UTC saat ini.
- Menambahkan fase khusus `checkoutCapturing` dan `checkoutValidating` agar kegagalan gate kembali ke layar Check Out, bukan Check In.
- `VisitorDetail.photoData` tidak lagi memakai field `photo` (path) sebagai pengganti `photo_data`.
- Tidak mengubah endpoint CRM, threshold gate, alur check-in, atau layout utama.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

- `visitor-checkin`: Check Out berubah dari submit langsung menjadi capture baru + gate + submit foto baru.
- `kiosk-runtime`: menambahkan alur capture otomatis untuk Check Out.

## Impact

- **Code**: state machine, `KioskCubit`, `KioskShell`, `VisitorDetail`.
- **UI**: layar Check Out memakai capture/validasi yang sama dengan Check In.
- **CRM**: payload checkout membawa `photo_data` base64 baru; `checkin_at` dipertahankan.
- **Tests**: state machine, cubit, widget shell, dan payload checkout.
- **Risks**: gate warning pada checkout membutuhkan override; kamera harus siap saat Check Out; perubahan fase perlu memperbarui semua switch dan test.
