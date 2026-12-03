# Proposal

## Why

`CrmApi.getVisitorDetail` saat ini mem-parse body respons sebelum memeriksa status HTTP. Akibatnya respons non-200 (misalnya 404) dipetakan menjadi `CrmErrorKind.invalidResponse`, bukan `CrmErrorKind.http`, dan dua test CRM gagal. Perilaku yang benar sudah tertulis di spec `crm-integration`, jadi ini adalah regresi implementasi, bukan perubahan kontrak.

## What Changes

- Mengembalikan pemeriksaan `statusCode != 200` sebelum body di-parse pada `getVisitorDetail`.
- Memastikan respons 400/404/410 tetap menghasilkan `CrmException.http` dengan `statusCode` aslinya.
- Menjalankan ulang test CRM dan seluruh suite.
- Tidak mengubah endpoint, payload, autentikasi, atau kontrak API CRM.
- Tidak ada perubahan requirement; spec `crm-integration` sudah mencakup perilaku ini.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

Tidak ada. Perilaku yang diinginkan sudah ada di spec `crm-integration`.

## Impact

- **Code**: `lib/features/kiosk/data/crm/crm_api.dart`.
- **Tests**: `test/features/kiosk/data/crm/crm_api_test.dart` diharapkan kembali lulus.
- **APIs**: tidak ada perubahan kontrak; hanya pemetaan error HTTP yang dikembalikan ke perilaku spec.
- **Risks**: respons non-200 dengan body JSON yang valid sekarang ditolak sebagai error HTTP, sesuai kontrak yang sudah ditetapkan.
