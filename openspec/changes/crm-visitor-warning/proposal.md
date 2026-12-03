# Proposal

## Why

Backend CRM mengembalikan **HTTP 400** untuk beberapa kondisi yang berbeda: visitor sudah `out`, `validasidata=false`, `levelone_validation=false`, kode tidak ditemukan, dan autentikasi gagal. `CrmApi` saat ini membuang body 400 dan langsung melempar `CrmException.http`, sehingga semua kondisi tampil sebagai error generik `Data Not Found !`. Pengunjung tidak mendapat warning yang sesuai.

## What Changes

- Membaca body JSON pada respons non-200 sebelum memetakan error.
- Menambahkan jenis rejection CRM:
  - visitor ada tetapi sudah `out`;
  - visitor ada tetapi belum divalidasi / validasi level satu belum selesai;
  - kode visitor tidak ditemukan;
  - autentikasi perangkat gagal;
  - 400 lain yang tidak dikenali.
- Menampilkan warning memakai modal yang sudah ada:
  - `DeniedModal` untuk visitor `out` dan belum divalidasi;
  - `ErrorModal` untuk kode tidak ditemukan, autentikasi, dan 400 generik.
- Tidak menambah phase/modal baru dan tidak mengubah alur check-in/check-out.
- Tidak melakukan retry untuk HTTP 400.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

- `crm-integration`: pemetaan respons 400 diperluas agar body envelope diproses dan rejection visitor ditampilkan sebagai warning yang sesuai.

## Impact

- **Code**: `CrmApi`, `CrmException`, `KioskCubit.scan`, `ErrorModal` title.
- **UI**: `DeniedModal` dan `ErrorModal` yang sudah ada; teks warning lebih spesifik.
- **API**: mengikuti envelope backend `status`, `error`, dan `data`; tidak mengubah endpoint.
- **Tests**: respons 400 untuk out, not validation, not validation level one, not found, not authentication, dan 400 generik.
- **Risks**: backend memakai 400 untuk sukses/penolakan bisnis; parsing body wajib dibatasi agar respons HTML/empty tetap dipetakan sebagai error HTTP.
