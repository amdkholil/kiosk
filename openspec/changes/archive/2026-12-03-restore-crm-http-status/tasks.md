# Tasks

## 1. Perbaikan pemetaan HTTP

- [x] 1.1 Aktifkan kembali pemeriksaan `response.statusCode != 200` sebelum `_parseVisitor` di `lib/features/kiosk/data/crm/crm_api.dart`; verifikasi respons 404 menghasilkan `CrmErrorKind.http` dengan `statusCode` 404.
- [x] 1.2 Jalankan `fvm flutter test test/features/kiosk/data/crm/crm_api_test.dart`; verifikasi seluruh test CRM lulus.

## 2. Verifikasi regresi

- [x] 2.1 Jalankan `fvm flutter analyze` dan seluruh `fvm flutter test`; verifikasi tidak ada regresi baru.

## Workflow follow-up

- Arsipkan change setelah test CRM dan suite utama lulus.
