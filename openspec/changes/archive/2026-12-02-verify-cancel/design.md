# Design

## Context

`VerifyScreen` menempatkan CTA 688x88 di (40,1128) dan catatan privasi di (40,1240). `KioskShell` sudah memiliki `cubit.reset()` yang membatalkan scan token, timer auto-return, dan membersihkan state.

## Goals / Non-Goals

**Goals:**
- Jalan keluar yang jelas dari layar verifikasi tanpa menutup aplikasi.
- Tidak mengganggu hierarki CTA utama dan layout kamera/detail.

**Non-Goals:**
- Tidak menambah konfirmasi modal; belum ada data yang dikirim.
- Tidak mengubah hotspot close aplikasi di kiri bawah.

## Decisions

### 1. Posisi tombol

```
CTA utama   (40,1128) 688x88
Cancel      (264,1240) 240x56   -> x = (768 - 240) / 2
Privasi     (40,1316) 688x18
```

- Jarak 24 px dari CTA, jadi tidak menempel dan sulit salah tekan.
- Tidak menimpa hotspot close (10,1250 71x91).
- Catatan privasi turun dari 1240 ke 1316; masih di dalam kanvas.

### 2. Gaya dan perilaku

- Memakai `KioskButton` varian `ghost` (outline, teks sekunder), tinggi 56.
- `onCancel` baru di `VerifyScreen`, diisi `cubit.reset` oleh `KioskShell`.
- Tombol dirender hanya ketika `!hideAction`; fase capturing/validating/submitting/success/denied/error sudah memakai `hideAction` atau modal.
- Label `Cancel` dengan ikon panah kiri dekoratif.

### 3. Alternatif yang ditolak

- Ikon back di header: bersaing dengan logo/step dan target kecil.
- Side-by-side dengan CTA: CTA menyusut drastis.
- Konfirmasi dialog: berlebihan untuk aksi yang belum mengirim data.

## Risks / Trade-offs

- **Salah tekan** → jarak 24 px + gaya ghost + target 56 px.
- **Golden berubah** → regenerasi `verify_checkin.png` dan `verify_checkout.png`.

## Migration Plan

Tidak ada migrasi data/konfigurasi. Perubahan hanya UI dan wiring callback.
