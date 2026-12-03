# Tasks

## 1. Implementasi header

- [x] 1.1 Tambahkan default `Accept: application/json` pada `DioTransport.get` dengan urutan `{'Accept': 'application/json', ...?headers}`; verifikasi `flutter analyze` bersih
- [x] 1.2 Terapkan `Accept` + `X-Requested-With: XMLHttpRequest` di `DioTransport._options` dan `CrmApi` (GET + PUT); verifikasi `flutter analyze` bersih

## 2. Test

- [x] 2.1 Tangkap header GET di `_FakeTransport` dan assert `Accept == application/json` pada pemanggilan `getVisitorDetail`; verifikasi test lulus
- [x] 2.2 Assert header tetap ada pada setiap percobaan retry GET; verifikasi test dengan `max_get_retries` > 0 lulus
- [x] 2.3 Tambah test override: panggil `DioTransport.get` dengan `Accept` kustom dan assert server menerima nilai kustom; verifikasi test lulus
- [x] 2.4 Assert GET dan PUT membawa `Accept` + `X-Requested-With` di server test; verifikasi test lulus

## 3. Verifikasi

- [x] 3.1 Jalankan `flutter test test/features/kiosk/data/crm` dan `flutter analyze`; verifikasi seluruh test lulus
- [x] 3.2 Jalankan `openspec validate crm-accept-json --strict`; verifikasi change valid

## Workflow follow-up

- Commit, push, dan build Windows hanya setelah diminta.
