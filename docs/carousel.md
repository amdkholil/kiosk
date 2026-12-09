# Carousel Idle

Layar idle memuat banner/video dari endpoint CRM dan menyimpannya di cache
lokal. Data yang ditampilkan selalu berasal dari cache, bukan langsung dari
respons API.

## Sumber data

```text
GET {crm_base_url}api/kiosk/carousel
Basic Auth: username/password perangkat
```

Respons:

```json
{
  "count": 1,
  "results": [
    {
      "id": 1,
      "title": "Welcome",
      "subtitle": "AREA31",
      "media_type": "image",
      "media_url": "/media/kiosk/carousel/file.png",
      "updated_at": "2026-12-08T10:30:00"
    }
  ]
}
```

`media_url` boleh berupa path relatif terhadap `crm_base_url` atau URL absolut.
`updated_at` diperlakukan sebagai string versi, bukan tanggal dengan timezone.

## Penyimpanan lokal

Database dan file media berada di application support directory pengguna:

```text
<application support>/carousel/carousel.db
<application support>/carousel/media/
```

Skema database menyimpan `id`, `position`, `media_url`, `media_type`, `title`,
`subtitle`, `updated_at`, `local_path`, dan `synced_at`.

## Sinkronisasi

- Saat startup: cache dibaca lebih dulu, lalu sinkronisasi berjalan di background.
- Berikutnya: setiap awal jam dinding.
- Jika API gagal, cache lama tetap dipakai.
- Jika API mengembalikan `results` kosong, cache lama dipertahankan.
- Item baru atau `updated_at` berubah diunduh; item yang tidak berubah tidak
  diunduh ulang.
- Item yang hilang dari API dihapus dari database dan file lokalnya dibersihkan.
- Unduhan memakai file sementara dan rename atomik; file lama tidak dirusak bila
  unduhan terputus.

## Playback

| `media_type` | Perilaku |
|---|---|
| `image` | ditampilkan 12 detik lalu slide berikutnya |
| `video` | diputar penuh lalu slide berikutnya |

Cache kosong dan sinkronisasi belum berhasil → kiosk memakai `welcome_media`
dari config sebagai fallback. File media rusak/hilang → fallback poster dan
slide dilewati setelah batas waktu kegagalan.

### Navigasi manual

Kartu hero bisa digeser horizontal:

- Geser ke kiri minimal 80 px → slide berikutnya.
- Geser ke kanan minimal 80 px → slide sebelumnya (putaran dari ujung daftar).
- Gerakan vertikal diabaikan; gesture tidak aktif bila hanya ada satu slide.
- Swipe mereset durasi tampil slide, lalu autoplay tetap berjalan seperti biasa.
- Gesture hanya pada area kartu hero; dot dan counter tetap non-interaktif.
