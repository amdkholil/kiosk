# Design

## Context

`KioskCanvas` membungkus kanvas logis 768x1366 dengan `Center > FittedBox(contain)`. `Center` memberi loose constraints, sehingga `FittedBox` memilih ukuran natural child dan hanya mengecil saat layar lebih kecil. Di layar 1200x1920, kanvas tetap 768x1366.

Gejala di perangkat:

```
layar 1200x1920
+--------------------------------------+
|        margin atas/bawah besar       |
|    +--------------------+            |
|    |  768 x 1366        |            |
|    |  tidak di-upscale  |            |
|    +--------------------+            |
+--------------------------------------+
```

## Goals / Non-Goals

**Goals:**
- Kanvas mengisi layar dengan `BoxFit.contain` (upscale dan downscale).
- Letterbox hanya pada satu sumbu sesuai rasio.

**Non-Goals:**
- Tidak mengubah ukuran logis 768x1366 atau layout layar.
- Tidak mengubah golden 768/384.

## Decisions

### 1. `SizedBox.expand` di sekitar `FittedBox`

```dart
ColoredBox(
  color: KioskColors.background,
  child: SizedBox.expand(
    child: FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(width: kioskWidth, height: kioskHeight, child: ...),
    ),
  ),
)
```

- `SizedBox.expand` memberi tight constraints sehingga `FittedBox` mengisi layar lalu menskalakan child.
- Alternatif `LayoutBuilder + Transform.scale` ditolak: menghitung skala manual, lebih rawan dan tidak menangani alignment.
- Alternatif `FittedBox` langsung di `ColoredBox` bergantung pada parent; `SizedBox.expand` eksplisit.

### 2. Verifikasi

- Viewport 1200x1920: logo header dirender lebih besar dari 294 px (skala 1.4056 → ~413 px), dan tinggi kanvas mendekati 1920.
- Viewport 384x683: kanvas tetap mengecil seperti sekarang.

## Risks / Trade-offs

- **Letterbox** tetap ada pada sumbu yang tidak dominan (mis. 60 px kiri-kanan di 1200x1920). Ini konsekuensi `contain` dan dipertahankan.
- **Golden** tidak berubah karena viewport golden tetap 768 dan 384.

## Migration Plan

Tidak ada migrasi. Cukup rebuild aplikasi.
