# AREA31 Kiosk — UI Design

Desain ulang tampilan kiosk (portrait **768 × 1366**) dengan tema gelap bernuansa amber.
Dibuat di FigCraft dari spec yang ada di `openspec/specs/`.

- File desain: [`area31-kiosk-ui.figcraft`](area31-kiosk-ui.figcraft)
- Preview PNG (2×): [`exports/`](exports)
- Acuan parity kanvas: [`../docs/ui-parity.md`](../docs/ui-parity.md)

## Halaman desain

### 01 · Screens

| Frame | File | Keterangan |
|---|---|---|
| Idle / Home | `exports/01-idle.png` | Video slider di atas, panah + zona scan QR, langkah alur, footer bantuan |
| Verify / Check In | `exports/02-verify-check-in.png` | Kamera + panduan oval wajah, detail pengunjung dari CRM, tombol **Check In** |
| Verify / Check Out | `exports/03-verify-check-out.png` | Varian status `in`, tombol **Check Out** (outline amber) |

### 02 · States

Modal 624 × 420 di atas scrim 72%:

| Frame | File | Konteks |
|---|---|---|
| Loading | `exports/04-modal-loading.png` | Idle → setelah QR di-scan, saat `GET visitor/api/detail` |
| Success | `exports/05-modal-success.png` | Verify → setelah `PUT .../status` berhasil |
| Denied | `exports/06-modal-denied.png` | Idle/Verify → status `out`, `levelone_validation` gagal, atau status tak dikenal |
| Error | `exports/07-modal-error.png` | Idle/Verify → network, API non-200, timeout, atau config tidak valid |

### 03 · System

`exports/08-design-system.png` — color tokens, type scale, komponen, aturan layout, dan contrast.

## Design tokens

| Token | Hex | Pemakaian | Contrast |
|---|---|---|---|
| Background | `#0E0C09` | Kanvas | — |
| Surface | `#17130E` | Card, sheet | — |
| Elevated | `#211A12` | Icon tile, chip netral | — |
| Border | `#3A2E1E` | Border card/chip (1.5 px) | — |
| Amber | `#F59E0B` | Aksen, CTA, status aktif | 9.1:1 di background |
| Amber bright | `#FBBF24` | Gradient CTA (atas), ikon outline | — |
| Ink | `#1A1206` | Teks di atas amber | 8.6:1 |
| Text | `#FDF6E9` | Judul, nilai data | 18.2:1 |
| Text secondary | `#C9B99F` | Body, subtitle | 9.6:1 |
| Text muted | `#9A876F` | Label kecil, footer | 5.3:1 |
| Success | `#34D399` | Check-in berhasil | 8.0:1 di `#0F2A1F` |
| Danger | `#F87171` | Denied, error | 6.4:1 di `#2A1210` |

Font: **Liberation Sans** (metrik Arial, sudah dibundel aplikasi).

| Peran | Ukuran / weight |
|---|---|
| Display | 30 / 700 |
| Headline | 22–26 / 700 |
| Body | 14–15 / 400 |
| Label | 10–10.5 / 700, tracking 2–2.6 |
| Angka jam | 22 / 700 |

## Layout & komponen

- Margin halaman 40 px, gutter 16 px, grid 8 px.
- Radius: 12 (ikon), 24 (media/scan zone), 32 (card), 44/999 (tombol & chip).
- Card: border 1.5 px, tanpa drop shadow (flat).
- Tombol aksi: 688 × 88, radius 44, gradient amber, ikon + label 22/700.
- Tombol sekunder: outline, tinggi 56, radius 999.
- Touch target minimum 56 px; fokus ring amber 2 px.
- Modal: 624 × 420, radius 32, scrim hitam 72%.

## Pemetaan ke spec

| Spec | Bagian desain |
|---|---|
| `openspec/specs/visitor-checkin` | Alur idle → verify → check-in/out; tombol hanya muncul untuk `waiting`/`in` yang tervalidasi |
| `openspec/specs/kiosk-runtime` | Panduan capture wajah otomatis ±350 ms setelah Check In (tanpa tombol foto terpisah) |
| `openspec/specs/face-visibility-gate` | Oval wajah + hint "Center your face in the oval" sebagai umpan balik capture |
| `openspec/specs/crm-integration` | Modal Loading (GET detail), Error (network/timeout/non-200), Denied (status/validasi) |
| `openspec/specs/manual-code-entry` | Footer idle menyediakan ruang input kode manual (tersembunyi/terlihat) |
| `openspec/specs/kiosk-configuration` | Error config memakai modal Error dengan pesan `Invalid Configuration !` |

## Catatan implementasi Flutter

- Pertahankan `KioskCanvas` 768 × 1366 + `FittedBox(BoxFit.contain)`; semua ukuran di atas memakai koordinat kanvas.
- Ganti warna hardcoded di `lib/ui/app_theme.dart` dan `lib/ui/design/kiosk_canvas.dart` dengan token di atas.
- Header memakai `assets/logo_header.png` (760 × 191) langsung tanpa background, di area kiri header.
- Lokasi scanner fisik ditandai pill amber "QR SCANNER IS BELOW THE SCREEN" di bagian bawah layar idle.
- Modal dirender sebagai overlay di frame yang sama (seperti overlay validasi saat ini), bukan route baru.
- Denied: spec meminta teks berkedip 500 ms (putih/merah); desain menampilkan state merah statis.
- Poster video memakai `assets/images/intro_poster.jpg`; QR pada desain adalah ilustrasi, bukan QR yang dapat dipindai.
- Layar error config sebaiknya memakai modal Error yang sama dengan kode/deskripsi spesifik.
