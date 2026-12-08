# Design

## Context

Lihat `proposal.md`. Kondisi saat ini:

- `MediaCubit` memutar `welcome_media` dari config memakai `KioskPlayer`.
- Belum ada database lokal, `path_provider`, atau mekanisme unduh file.
- `WelcomeMediaItem` hanya punya `source`, `poster`, `title`, `subtitle`, dan durasi.
- `MediaCubit` selalu memanggil `player.open`, sehingga belum mendukung slide image.
- Endpoint carousel memerlukan Basic Auth; file media publik dan `media_url` bisa relatif.

## Goals / Non-Goals

**Goals:**

- Cache carousel yang tahan restart dan gangguan jaringan.
- Sinkronisasi terjadwal dan aman terhadap kegagalan sebagian.
- Dukungan image dan video dari file lokal.
- Perilaku fallback yang jelas saat cache kosong atau media rusak.

**Non-Goals:**

- Panel admin atau pengelolaan carousel dari dalam kiosk.
- Upload media dari kiosk.
- Thumbnail video yang dibuat otomatis.
- Sinkronisasi real-time/websocket.

## Decisions

### D1. SQLite dengan `sqflite_common_ffi`

Gunakan `sqflite_common_ffi` + `sqlite3_flutter_libs` + `path_provider` + `path`.

Alternatif: `drift` (codegen lebih berat untuk kebutuhan kecil), `sembast` (bukan SQL), atau cache JSON (tidak memenuhi kebutuhan database). SQLite dipilih karena skema kecil, query sederhana, dan dukungan Windows/Linux matang.

Database dibuka lazily oleh repository di application support directory:

```text
<application support>/carousel/carousel.db
<application support>/carousel/media/
```

### D2. Skema database

```sql
CREATE TABLE carousel_items (
  id          INTEGER PRIMARY KEY,
  media_url   TEXT NOT NULL,
  media_type  TEXT NOT NULL,
  title       TEXT,
  subtitle    TEXT,
  updated_at  TEXT NOT NULL,
  local_path  TEXT,
  synced_at   TEXT NOT NULL
);

CREATE TABLE sync_state (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
```

`updated_at` disimpan sebagai string persis dari API karena tidak memiliki timezone. Perubahan string dianggap versi baru.

### D3. API dan repository

`CarouselApi` memakai `HttpTransport` yang sudah ada dengan Basic Auth dari `AppConfig`. Respons 200 diparse; `results` divalidasi per item. URL media relatif di-resolve dengan `crm_base_url.resolve(mediaUrl)`.

`CarouselRepository.sync()`:

1. fetch daftar;
2. jika gagal atau `results` kosong, pertahankan cache;
3. bandingkan item dengan DB;
4. unduh media yang baru/berubah;
5. tulis perubahan DB dalam transaksi;
6. hapus item dan file yang tidak ada di respons;
7. baca ulang dari DB dan kembalikan daftar final.

UI tidak pernah memakai respons API langsung.

### D4. Unduhan file

Gunakan `Dio` dengan stream ke file sementara :

```text
<id>_<hash(updated_at)><ext>.tmp
  -> rename ke <id>_<hash(updated_at)><ext>
```

Path final disimpan di DB setelah rename berhasil. File lama dihapus setelah item baru tersimpan. File yatim dibersihkan saat sync sukses dengan membandingkan isi direktori media terhadap `local_path` di DB.

Ekstensi diambil dari path URL; fallback `bin` bila tidak ada.

### D5. Penjadwalan per jam

Sinkronisasi pertama dijalankan setelah cache dimuat. Berikutnya dijadwalkan ke awal jam dinding:

```text
delay = waktu awal jam berikutnya - sekarang
```

Jika timer terlewat karena perangkat suspend, jadwal berikutnya dihitung ulang dari waktu sekarang. Timer tidak menghentikan playback; pembaruan daftar diterapkan setelah sync selesai.

### D6. Model media dan playback

`WelcomeMediaItem` diperluas dengan `mediaType` (`image`/`video`) dan `localPath`/source. Item config lama default ke `video`.

`KioskPlayer` diperluas dengan sinyal selesai putar agar video diputar penuh. Untuk image, `MediaCubit` memakai timer 12 detik.

UI idle memilih:

- `image` → `Image.file`;
- `video` → `KioskVideoPlayer` dengan `media_kit`;
- gagal/buka file gagal → fallback poster/placeholder, lanjut setelah `failedDelay`.

Judul/subjudul dan jumlah dot mengikuti `MediaState`.

### D7. Fallback dan konsistensi state

- Cache kosong → `welcome_media` config.
- API gagal/list kosong → cache tetap.
- Item yang sedang tampil masih ada setelah sync → pertahankan index item tersebut.
- Item yang sedang tampil hilang → pilih slide valid berikutnya (index 0).
- Daftar identik → tidak mengubah state playback.

## Risks / Trade-offs

- **SQLite native di Windows** → verifikasi `sqlite3_flutter_libs` ikut bundle installer; test CI Windows.
- **Media besar** → unduh streaming, batas ukuran/budget storage, dan cleanup.
- **URL signed kedaluwarsa** → simpan file lokal; jangan mengandalkan URL setelah download.
- **`updated_at` tanpa timezone** → bandingkan string, jangan parse tanggal.
- **Video tanpa durasi di API** → gunakan event completion player; perlu uji media_kit Windows.
- **Sync saat slide berjalan** → terapkan daftar baru setelah download selesai dan pertahankan item aktif bila masih ada.
- **DB/file tertinggal** → transaction + cleanup idempotent.

## Migration Plan

1. Tambahkan dependency dan inisialisasi SQLite.
2. Implementasikan skema, repository, API, dan downloader.
3. Integrasikan sinkronisasi startup/hourly ke `MediaCubit`.
4. Tambahkan dukungan image/video dan fallback.
5. Test unit/integration, lalu uji Windows dengan aset nyata.
6. Rollback: hapus wiring repository; `welcome_media` config tetap berfungsi.

## Open Questions

Tidak ada; keputusan produk sudah disepakati. Durasi video mengikuti file, image 12 detik, sync awal jam, cache dipertahankan saat API kosong/gagal.
