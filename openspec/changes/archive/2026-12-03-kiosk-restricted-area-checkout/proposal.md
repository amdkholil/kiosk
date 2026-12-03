# Proposal

## Why

Backend CRM menolak checkout dengan HTTP 409 dan body:

```json
{
  "error": "Visitor still has active restricted area.",
  "code": "active_restricted_area",
  "active_restrictions": 1
}
```

`CrmApi.updateStatus` saat ini membuang body non-200, sehingga `KioskCubit` menampilkan error generik `Failed to Get Data From Server [1002] !`. Petugas tidak tahu bahwa checkout diblokir karena visitor masih berada di restricted area.

## What Changes

- Membaca body JSON pada respons HTTP 409 dari endpoint status.
- Menambahkan `CrmErrorKind.restrictedAreaActive` untuk kode `active_restricted_area`.
- Menampilkan pesan spesifik pada `ErrorModal`:
  - judul `Checkout blocked`;
  - kode `ERR_RESTRICTED`;
  - pesan agar visitor checkout restricted area atau menghubungi petugas.
- Mempertahankan aturan backend: checkout tetap diblokir selama restricted area aktif.
- Mock CRM menambahkan skenario checkout 409 agar bisa diuji manual.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

- `crm-integration`: pemetaan error checkout diperluas untuk penolakan restricted area.

## Impact

- **Code**: `crm_client.dart`, `crm_api.dart`, `kiosk_cubit.dart`, `kiosk_status_modals.dart`.
- **UI**: `ErrorModal` yang sudah ada.
- **API**: tidak mengubah endpoint maupun aturan backend.
- **Tests**: API PUT 409, cubit checkout ditolak, widget ErrorModal.
- **Risks**: body 409 non-JSON atau kode lain tetap dipetakan sebagai error HTTP generik.
