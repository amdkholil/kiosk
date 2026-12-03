# Design

## Context

Lihat `proposal.md` untuk motivasi. Kontrak backend saat ini:

- `200` untuk visitor `waiting`/`in` yang ditemukan pada query utama.
- `400` untuk fallback `validasidata=false`, `levelone_validation=false`, status `out`, kode tidak ditemukan, dan autentikasi gagal.
- Body 400 tetap JSON dengan `status`, `error`, `detail`, dan `data`.

`CrmApi` sekarang memeriksa status HTTP sebelum membaca body, sehingga semua 400 menjadi `CrmException.http`.

## Goals / Non-Goals

**Goals:**

- Memetakan body 400 ke penolakan yang sesuai.
- Memakai `DeniedModal` yang sudah ada untuk out/belum validasi.
- Memakai `ErrorModal` untuk kode tidak ditemukan, autentikasi, dan 400 generik.
- Tidak menambah phase atau modal baru.

**Non-Goals:**

- Mengubah backend atau endpoint CRM.
- Mengubah alur check-in/check-out atau gate wajah.
- Menambah retry untuk HTTP 400.

## Decisions

### D1. Parse body 400 sebelum memetakan error

`CrmApi.getVisitorDetail` membaca body JSON pada respons HTTP 400. Respons non-400 (termasuk 500) tetap dipetakan sebagai error HTTP walau body memuat data visitor. Jika body bukan objek JSON, tetap dipetakan sebagai error HTTP biasa. Respons `200` tetap memakai `_parseVisitor` seperti sekarang.

### D2. Tipe rejection eksplisit

Tambahkan `CrmErrorKind.visitorRejected`, `visitorNotFound`, dan `notAuthenticated`. `CrmException` membawa `VisitorDetail? visitor` dan `String? serverStatus`.

- `visitorRejected`: body 400 memuat data visitor yang dapat diparse.
- `visitorNotFound`: `status` `ERROR` dan data kosong.
- `notAuthenticated`: `status` `Not Authentication`.
- 400 lain: `CrmErrorKind.http` dengan `statusCode=400`.

### D3. Rejection visitor ditampilkan sebagai denied

`KioskCubit.scan` menangkap `visitorRejected` dengan visitor tidak null, menyimpan visitor, menjalankan event `verifyDenied`, dan menampilkan `DeniedModal`. Ini memaksa penolakan meskipun `levelone_validation` di data bernilai true (kasus `validasidata=false`), sehingga app tidak salah mengizinkan check-in.

`DeniedModal` yang ada sudah memetakan:
- status `out` → “Your visit is already closed”;
- status `waiting`/`in` dengan `levelone_validation=false` → “Level one validation has not been completed”;
- status `waiting`/`in` lainnya → “Your visit has not been validated.”

### D4. Kode tidak ditemukan dan autentikasi memakai ErrorModal

`visitorNotFound` dan `notAuthenticated` masuk ke phase `error` dengan pesan spesifik. `ErrorModal` diberi pengenalan judul untuk pesan “not found” dan “authentication” agar tidak memakai judul generik.

### D5. Pesan 400 generik

HTTP 400 yang tidak dikenali menjadi `Permintaan ditolak server [1004] !`, bukan `Data Not Found !`. HTTP 404 tetap `Data Not Found !`.

## Risks / Trade-offs

- **Body 400 HTML/empty** → tetap dipetakan sebagai error HTTP; tidak crash.
- **Data visitor tidak lengkap** → `VisitorDetail.fromJson` memakai fallback string kosong; modal menampilkan status tidak dikenal.
- **Backend mengubah envelope** → parser harus defensif; status yang tidak dikenal jatuh ke 400 generik.
- **Status `error:false` pada 400 out** → data visitor tetap dianggap penolakan karena HTTP 400; app tidak memperlakukan sebagai check-in sukses.
- **Kode `validasidata=false` dengan `levelone_validation=true`** → typed rejection memaksa denied, bukan check-in.

## Migration Plan

1. Tambahkan tipe rejection/error dan parser body 400.
2. Hubungkan cubit ke `verifyDenied` untuk rejection visitor.
3. Perbarui pesan `ErrorModal`.
4. Tambahkan test API/cubit/widget.
5. Verifikasi dengan mock CRM dan kode nyata.

## Open Questions

Tidak ada.
