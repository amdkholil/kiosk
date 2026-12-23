# Design

## Context

Lihat `proposal.md`. Warna terpusat di `KioskPalette` (const) + `KioskColors` + `AppTheme.dark()`; ~30 warna hardcoded di 5 file (verify, modals, idle, status_chip, demo_camera). Jam ada di `IdleScreen` header (slot 508px, teks rata kanan, dibungkus `SecretTapDetector` 10x-tap).

## Goals / Non-Goals

Goals: palet terang terverifikasi kontras, saklar instan 56px di kiri jam (di luar area gesture), pilihan persisten.
Non-Goals: tema otomatis ikut jam/cahaya; ganti font; ubah alur tamu.

## Decisions

1. Token runtime non-const: `KioskPalette` tetap untuk nilai mentah, tambah resolver `KioskTheme.of(mode)` (plain data class, bukan const) yang dipilih dari `ValueNotifier<ThemeMode>` di level `KioskApp`; `MaterialApp(themeMode:)` + `theme:`/`darkTheme:` dari `AppTheme.light()/dark()`.
2. `KioskType` const dipecah: ukuran/weight tetap const, warna diambil dari resolver saat build (via `KioskText.style` yang sudah berupa fungsi).
3. Saklar: `IconButton` 56px ikon `dark_mode`/`light_mode`, di kiri slot jam, di luar `SecretTapDetector`; `onPressed` flip notifier + simpan `theme_mode` via `ConfigStore` (tanpa restart).
4. `theme_mode` di `AppConfig` (`dark` default, tolak selain itu); bootstrap baca untuk nilai awal notifier.
5. Goldens: duplikat tiap golden idle/verify/modals dengan sufiks `-light` (atau satu test parameterized); `main.dart` window background ikut tema.
6. Palet terang (dari riset ui-ux-pro-max, sudah cek kontras): bg #FFFBEB, kartu #FFFFFF, elevated #FCF6F0, border #EADBC0, teks #1C1917/#57534E/#78716C, fill amber-600 #D97706 + tinta #1A1206, teks aksen amber-800 #92400E, success #047857, danger #B91C1C.

## Risks / Trade-offs

- [Refactor const → runtime] → sentuh banyak file; mitigasi: resolver tipis, tidak ubah ukuran/spasi.
- [Lupa satu hardcode] → golden light-vs-dark diff test menangkapnya (screenshot per tema dibandingkan manual sekali, lalu jadi golden).
- [Teks amber-600 lolos di terang] → aturan: teks kecil selalu amber-800; lint manual via daftar token.

## Migration Plan

- Rollback: hapus resolver + kembalikan `dark()` (config lama tanpa `theme_mode` tetap valid via default). Tidak ada migrasi DB.
