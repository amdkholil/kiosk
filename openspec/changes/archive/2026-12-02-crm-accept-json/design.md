# Design

## Context

`DioTransport` membangun header lewat `_options(timeout, headers, basicAuth)`. Hanya `get()` dan `put()` yang memakainya; PUT menambahkan `Content-Type: application/x-www-form-urlencoded`. Saat ini tidak ada header `Accept` default.

## Goals / Non-Goals

**Goals:**
- Semua GET ke CRM meminta JSON secara eksplisit.
- Pemanggil tetap dapat menimpa `Accept`.
- Tidak mengubah perilaku PUT.

**Non-Goals:**
- Tidak menambah retry/parsing baru.
- Tidak mengubah kontrak autentikasi atau endpoint.

## Decisions

### 1. Default di `DioTransport._options` untuk semua request

```dart
final merged = <String, String>{
  'Accept': 'application/json',
  'X-Requested-With': 'XMLHttpRequest',
  ...?headers,
};
```

- Berlaku untuk GET dan PUT; body PUT tetap form-urlencoded.
- Urutan spread membuat header pemanggil menang.
- `CrmApi` juga mengirim header eksplisit; ini menjaga kontrak saat transport diganti implementasi lain (fake test) yang tidak memakai default `DioTransport`.
- `X-Requested-With` membuat `$request->expectsJson()` Laravel true walau `Accept` hilang di proxy.
- Alternatif hanya `Accept` di GET ditolak karena error submit (PUT) tetap HTML.
- Alternatif `BaseOptions.headers` setara, tetapi `_options` lebih mudah diuji dan tetap bisa ditimpa per request.

### 2. Test di dua level

- Fake transport di `crm_api_test.dart` menangkap header GET; assert default dan assert setiap retry.
- Test override memanggil `DioTransport.get` dengan `Accept: application/vnd.api+json` dan memastikan nilai itu yang terkirim.

## Risks / Trade-offs

- **Server/proxy mengabaikan header** → jika response tetap HTML, error berasal dari web server atau route yang mengembalikan HTML; perlu dicek `Content-Type`.
- **Filter proxy memakai Accept** → header eksplisit justru membantu.

## Migration Plan

Tidak ada migrasi. Perubahan hanya header permintaan; config dan API tidak berubah.
