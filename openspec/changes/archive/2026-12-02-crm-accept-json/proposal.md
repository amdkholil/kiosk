# Proposal

## Why

Permintaan GET detail pengunjung saat ini tidak mengirim header `Accept`, sehingga server/API dapat memilih format respons lain (HTML atau default) dan kiosk gagal mem-parse JSON. Kontrak CRM sebaiknya menyatakan bahwa kiosk meminta JSON secara eksplisit.

## What Changes

- `DioTransport` mengirim default `Accept: application/json` dan `X-Requested-With: XMLHttpRequest` untuk setiap permintaan (GET dan PUT).
- `CrmApi` juga menyatakan header yang sama secara eksplisit agar kontrak tetap berlaku pada implementasi transport lain (mis. fake di test).
- Header default digabung dengan header pemanggil; nilai dari pemanggil menang bila ingin menimpa.
- Tambah test yang memverifikasi header pada GET/PUT, termasuk retry, dan test override.
- Body PUT status tidak berubah (tetap `application/x-www-form-urlencoded`).

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

- `crm-integration`: menambah requirement bahwa setiap permintaan CRM mengirim header JSON dan AJAX.

## Impact

- `lib/features/kiosk/data/crm/dio_transport.dart`
- `test/features/kiosk/data/crm/crm_api_test.dart`
- `openspec/specs/crm-integration/spec.md` (melalui delta pada change ini)
