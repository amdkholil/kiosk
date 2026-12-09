# Design

## Context

Lihat `proposal.md`. Kondisi saat ini:

- `IdleScreen._HeroCard` adalah `ClipRRect` + `Stack` berisi video/image, gradient, judul, subtitle, dan dot.
- `MediaCubit` memiliki `next()` yang membatalkan timer, mengubah index, membuka media, lalu menjadwalkan ulang.
- Belum ada `previous()`.
- `KioskShell._buildIdle` membuat `IdleScreen` dari state `MediaCubit`.

## Goals / Non-Goals

**Goals:**

- Navigasi manual yang tidak mengganggu player video tunggal.
- Threshold gesture yang jelas dan tidak mudah terpicu tap biasa.
- Autoplay tetap berjalan setelah swipe.

**Non-Goals:**

- Drag-follow/animasi slide mengikuti jari.
- `PageView` dengan banyak controller video.
- Perubahan sumber media, cache, atau jadwal sync.
- Gesture pada area selain kartu hero.

## Decisions

### D1. GestureDetector di `_HeroCard`

`_HeroCard` menerima `onSwipeLeft` dan `onSwipeRight`. Widget membungkus Stack dengan `GestureDetector`:

```text
onHorizontalDragStart -> simpan x awal
onHorizontalDragUpdate -> akumulasi dx
onHorizontalDragEnd:
  if |dx| >= 80 && |dx| > |dy| * 1.2:
      dx < 0 ? onSwipeLeft : onSwipeRight
```

`HitTestBehavior.opaque` dipakai agar gesture diterima di seluruh kartu termasuk area video. `NoVideoControls` tetap dipertahankan supaya `Video` tidak menangkap gesture.

### D2. `MediaCubit.previous()`

`previous()` menyerupai `next()`:

```text
cancel timer
index = (index - 1 + count) % count
emit index, failed=false
open current
reschedule if playing
```

`next()` dipakai untuk geser kiri; `previous()` untuk geser kanan. Keduanya mereset timer otomatis.

### D3. Wiring

`KioskShell._buildIdle` meneruskan:

```dart
onSwipeLeft: cubit.next,
onSwipeRight: cubit.previous,
```

`IdleScreen` meneruskan ke `_HeroCard`. Tidak ada state baru di layer UI.

### D4. Threshold dan perlindungan

- Minimal 80 px.
- Horizontal harus lebih dominan dari vertikal.
- Diabaikan jika `count <= 1`.
- Tap biasa tidak memicu perpindahan.
- Gesture tidak mempengaruhi jam 10x atau input scanner.

## Risks / Trade-offs

- **Video gesture conflict** → `NoVideoControls` dan tes widget dipakai untuk memastikan gesture diterima parent.
- **Swipe tidak terasa live** → disengaja; stabilitas player lebih penting daripada drag-follow.
- **Timer race** → token playback di `MediaCubit` tetap dipakai untuk membatalkan wait lama.
- **Loop index** → wrap-around diuji untuk pertama dan terakhir.
- **Surface video** → perpindahan slide memang membuka ulang video, sesuai spec.

## Migration Plan

1. Tambahkan `previous()` dan test cubit.
2. Tambahkan gesture ke `IdleScreen._HeroCard` dan test widget.
3. Wire callback di `KioskShell`.
4. Perbarui docs bila perlu.
5. Rollback: hapus gesture dan `previous()`, kembalikan `_HeroCard` tanpa callback.

## Open Questions

Tidak ada.
