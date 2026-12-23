# Proposal

## Why

Kiosk dipasang di ruangan terang membuat tema gelap sulit dibaca dan identitas amber tenggelam. Operator butuh saklar tema manual yang langsung terlihat — di samping kiri jam layar idle — tanpa membuka halaman Config.

## What Changes

- Palet terang `KioskPalette.light` (kertas amber #FFFBEB, kartu putih, teks stone, amber-600 fill + amber-800 teks, status emerald/red-700) dengan kontras teks ≥4.5:1.
- Tombol saklar tema manual di kiri jam layar idle: lingkaran 56px, ikon bulan/matahari, instan tanpa restart, pilihan tersimpan ke config.
- Token warna runtime non-const; ~30 warna hardcoded di 5 file pindah ke token.
- Goldens versi terang; background window native ikut tema.

## Capabilities

### New Capabilities

- (tidak ada)

### Modified Capabilities

- `kiosk-ui`: keterbacaan dan target sentuh berlaku di kedua tema; saklar tema di header idle.
- `kiosk-configuration`: field baru `theme_mode` (`dark`/`light`, default `dark`), ikut tersimpan dan bertahan saat restart.

## Impact

- Kode: `lib/core/ui/theme/` (palet + resolver non-const), 5 file hardcode warna, `IdleScreen` (tombol saklar), state tema di level app, `AppConfig` (`theme_mode`), goldens terang.
- Tidak ada perubahan alur tamu, CRM, kamera, maupun face.
