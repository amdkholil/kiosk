# Log Aplikasi

Kiosk menulis log runtime ke file harian secara otomatis tanpa setting
tambahan.

## Lokasi file

- **Windows:** `%LOCALAPPDATA%\AREA31 Kiosk\logs\kiosk-YYYY-MM-DD.log`
- **Linux:** `~/.local/share/AREA31 Kiosk/logs/kiosk-YYYY-MM-DD.log`

Satu file per hari (tanggal lokal), ditambahkan (append) selama hari yang
sama. Format tiap baris:

```text
2026-12-22 11:13:14.253 [ERROR] CRM transport failure {"method":"GET","url":"...","error_type":"timeout","duration_ms":8000}
```

## Retensi 7 hari

Kiosk menghapus file `kiosk-YYYY-MM-DD.log` yang lebih tua dari **7 hari**
saat startup dan saat tanggal berganti. File yang berumur 7 hari atau kurang
tetap disimpan. File lain di folder log tidak disentuh.

## Isi dan redaksi

- `debugPrint` aplikasi, error tak tertangkap (`FlutterError.onError`,
  error platform), dan kegagalan CRM/transport dicatat ke file.
- Kegagalan CRM memuat `url`, `method`, `error_type` (`timeout`, `connection`,
  `http`, `bad_certificate`, `unknown`), `duration_ms`, dan `status_code`
  bila ada.
- Tombol **Test** di halaman konfigurasi juga mencatat hasil tes koneksi/login:
  `Connection test OK` (INFO) saat berhasil atau `Connection test failed`
  dengan `reason` (`auth`, `http`, `timeout`, `transport`, `invalid_url`,
  `missing_credentials`) bila gagal; password tidak pernah ditulis.
- Nilai dengan kunci sensitif (`password`, `username`, `authorization`,
  `token`, `secret`, `photo_data`, `credential`, `api_key`) ditulis sebagai
  `[REDACTED]`.
- Baris/body yang melebihi 2048 karakter dipotong dan diberi penanda
  `[TRUNCATED]`.
- Penulisan log bersifat fail-safe: kegagalan membuat/menulis/menghapus file
  tidak menghentikan atau mengganggu alur kiosk.

## Membuka log dari aplikasi

Di halaman konfigurasi (Basic) tersedia tombol **Buka File Log** yang membuka
file log harian terbaru dengan aplikasi default OS. Jika belum ada file log,
tombol membuka folder log.

## Saat menangani masalah produksi

1. Buka folder log di mesin kiosk.
2. Ambil file `kiosk-YYYY-MM-DD.log` pada tanggal kejadian.
3. Cari `[ERROR]`/`[WARN]` di sekitar waktu kejadian — baris `CRM transport
   failure` menunjukkan URL dan tipe kegagalan (mis. timeout vs connection).
