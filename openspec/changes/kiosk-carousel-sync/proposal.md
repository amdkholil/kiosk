# Proposal

## Why

Carousel idle saat ini hanya memakai `welcome_media` statis dari config. Operator tidak bisa mengganti banner/video tanpa mengubah config dan membangun ulang aplikasi. Endpoint `/api/kiosk/carousel` sudah menyediakan daftar media, tetapi kiosk perlu cache lokal agar tetap tampil saat jaringan atau server bermasalah.

## What Changes

- Menambahkan sinkronisasi carousel dari `GET /api/kiosk/carousel` memakai Basic Auth perangkat.
- Menyimpan item carousel ke **SQLite lokal**; layar idle selalu membaca dari database lokal, bukan langsung dari respons API.
- Mengunduh `media_url` ke storage lokal dan memetakan hasilnya ke file lokal.
- Menjalankan sinkronisasi saat startup dan setiap awal jam.
- Mendukung slide `image` dan `video`:
  - image tampil selama 12 detik;
  - video diputar penuh;
  - slide berganti otomatis.
- Menghapus item dan file lokal yang sudah tidak ada di API.
- Mempertahankan cache jika API gagal atau mengembalikan list kosong.
- Memakai `welcome_media` config sebagai fallback bila cache masih kosong.
- Menangani `media_url` relatif terhadap `crm_base_url` serta URL absolut.

## Capabilities

### New Capabilities

- `kiosk-carousel`: sinkronisasi, cache SQLite, download media, dan pemutaran carousel image/video di layar idle.

### Modified Capabilities

Tidak ada. Konfigurasi `welcome_media` tetap berlaku sebagai fallback.

## Impact

- **Dependencies**: `sqflite_common_ffi`, `sqlite3_flutter_libs`, `path_provider`, `path`.
- **Code**: API carousel, repository SQLite, downloader media, `MediaCubit`/`MediaState`, UI idle image/video.
- **Storage**: database dan file media di application support directory.
- **Network**: endpoint carousel dan file media; Basic Auth hanya untuk API.
- **Risks**: signed/relative URL, file media besar, video duration, cache cleanup, dan startup tanpa jaringan.
