# Desain UI Kiosk

Dokumen ini menggantikan paritas Qt lama. Sumber visual ada di
[`../design/area31-kiosk-ui.figcraft`](../design/area31-kiosk-ui.figcraft) dan
[`../design/README.md`](../design/README.md).

## Kanvas

- Logis **768 x 1366** (portrait), diskalakan dengan `FittedBox(contain)` oleh
  `KioskCanvas`.
- Satu `KioskCanvas` membungkus layar dasar dan modal di `KioskShell`; layar
  idle/verifikasi dirender dalam mode `embedded`.
- Hotspot close transparan 71x91 di (10,1250) hanya dirender bila `onClose`
  diberikan, dan berada di lapisan teratas.

## Layar

### Idle

`features/kiosk/presentation/idle/idle_screen.dart`

- Header logo (`assets/logo_header.png`) + jam/tanggal.
- Kartu video 688x432 di (40,152): poster/video, gradient, judul/subjudul slide,
  dot slider (tersembunyi bila hanya satu slide) dan counter.
- Kartu scan QR 688x520 di (40,616): eyebrow, judul, panah chevron beranimasi,
  zona QR dekoratif, hint jarak.
- Langkah alur 1-2-3, pill `QR SCANNER IS BELOW THE SCREEN`, footer bantuan.
- Input kode manual (jika diaktifkan) menggantikan pill scanner dan footer.

### Verifikasi

`features/kiosk/presentation/verify/verify_screen.dart`

- Header logo + `STEP 2 / 3` atau `CHECK-OUT`.
- Kartu kamera 688x470: preview/fallback, oval wajah dashed, corner bracket,
  badge live/face check, hint `Center your face in the oval` atau
  `Camera not ready`.
- Kartu detail 688x446: avatar inisial, nama, perusahaan, chip status,
  Visit ID / Purpose / Site, catatan CRM.
- CTA 688x88: `Check In` gradient terisi, `Check Out` outline; target sentuh 88 px.

## Modal status

`features/kiosk/presentation/modals/kiosk_status_modals.dart`

| Modal | Kapan | Isi |
|---|---|---|
| Loading | `verifying`, `submitting` | Spinner, skeleton, progres |
| Success | `success` | Nama, Visit ID, waktu, progres auto-return |
| Denied | `denied` | Alasan per status, chip status, Back to home |
| Error | `error` | Judul adaptif, pesan, kode (`ERR_CONFIG`/`ERR_NETWORK`/`ERR_UNEXPECTED`) |

Semua memakai kartu 624 x 420 di atas scrim 72%, diturunkan dari `KioskState.phase`
(tidak ada state modal terpisah). Denied tidak memakai teks berkedip.

## Token

Definisi di `lib/core/ui/theme/design_tokens.dart`.

| Token | Nilai |
|---|---|
| Background | `#0E0C09` |
| Surface / Elevated / Modal | `#17130E` / `#211A12` / `#1B1611` |
| Border | `#3A2E1E` |
| Amber / Bright / Deep | `#F59E0B` / `#FBBF24` / `#B45309` |
| Ink | `#1A1206` |
| Text / Secondary / Muted | `#FDF6E9` / `#C9B99F` / `#9A876F` |
| Success / Danger | `#34D399` / `#F87171` |

Font **Liberation Sans** (dibundel). Ukuran: display 30/700, title 26/700,
headline 22/700, body 15/400, label 10.5/700 dengan tracking 2.6.

Kontras diuji di `test/core/ui/theme/design_tokens_test.dart` (teks >= 4.5:1,
kontrol >= 3:1). Radius: 12 ikon, 24 media, 32 kartu, 44/999 aksi.

## Aset

- `assets/logo_header.png` — logo header (tanpa background).
- `assets/images/intro_poster.jpg` — poster fallback.
- `assets/video/intro.mp4` — slide pertama contoh.
- `assets/audio/*.mp3` — prompt suara.
- QR pada kartu scan digambar dengan `CustomPainter`, bukan aset.

## Test visual

Golden berada di samping test layar:

```
test/features/kiosk/presentation/idle/goldens/
test/features/kiosk/presentation/verify/goldens/
test/features/kiosk/presentation/modals/goldens/
```

Regenerasi dengan `flutter test --update-goldens <path-test>`.
