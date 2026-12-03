# Design

## Context

Endpoint `PUT visitor/api/{nomorvisit}/status` mengembalikan HTTP 409 dengan body JSON saat checkout ditolak:

```json
{"error": "Visitor still has active restricted area.", "code": "active_restricted_area", "active_restrictions": 1}
```

`CrmApi.updateStatus` langsung melempar `CrmException.http` tanpa membaca body. Akibatnya pesan spesifik hilang.

## Decisions

### D1. Parse body hanya untuk HTTP 409

`CrmApi.updateStatus` membaca body JSON ketika `statusCode == 409`. Kode `active_restricted_area` dipetakan ke `CrmErrorKind.restrictedAreaActive`. Respons 409 lain atau body non-JSON tetap menjadi `CrmErrorKind.http`.

### D2. Pesan khusus di cubit

`KioskCubit._messageFor` memetakan `restrictedAreaActive` ke pesan yang dapat ditampilkan `ErrorModal`, tanpa menambah phase baru.

### D3. Judul modal khusus

`ErrorModal` mengenali pesan restricted area dan memakai judul `Checkout blocked` serta kode `ERR_RESTRICTED`. Tidak ada modal baru.

## Non-Goals

- Mengubah aturan backend yang memblokir checkout.
- Menutup restricted area otomatis dari kiosk.
- Menambah alur checkout restricted area di kiosk.

## Risks / Trade-offs

- Pesan bergantung pada kontrak `code` backend; jika kode berubah, kiosk kembali ke error generik.
- Body 409 non-JSON tidak boleh membuat crash; parser defensif.
