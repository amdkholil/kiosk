# Design

## Context

Lihat `proposal.md` untuk motivasi. Saat ini `UvcCameraService.initialize()`
membuka device USB, membuat texture, menjalankan `startPreviewAuto`, lalu
membiarkan stream preview menyala selama aplikasi hidup. `KioskServices.start()`
memanggil initialize saat startup dengan retry. Halaman config belum menerima
`CameraService`, dan field kamera masih berada di kartu Basic.

## Goals / Non-Goals

**Goals:**
- Opsi B: device USB tetap terbuka, stream preview hanya ON saat dibutuhkan
  (layar check-in dan modal Preview Kamera).
- Kartu Kamera terpisah di halaman setting + tombol/modal preview on-demand.
- Race start/stop preview dan capture aman; error kamera bisa di-retry.

**Non-Goals:**
- Tidak menutup/membuka ulang USB device (itu Opsi C).
- Tidak menampilkan preview permanen di halaman setting.
- Tidak mengubah field setting kamera yang sudah ada maupun perilaku kamera
  demo (preview demo statis; activate/deactivate no-op).

## Decisions

- **Kontrak `CameraService`**: tambah `bool get isPreviewing`,
  `Future<void> activatePreview()`, `Future<void> deactivatePreview()`.
  `isReady` tetap berarti device siap (device sudah terbuka); `isPreviewing`
  menandai stream aktif. Implementasi UVC menjaga `_previewing` dan error.
- **`UvcCameraService`**:
  - `initialize()` membuka USB, membuat texture, memilih mode dengan
    `startPreviewAuto`, menyimpan `_mode`, menerapkan `previewTransform`, lalu
    memanggil `stopPreview()` sehingga device siap tetapi stream OFF.
  - `activatePreview()` idempotent: jika belum siap/previewing, pakai mode
    tersimpan untuk `startPreview(mode)` (fallback `startPreviewAuto` bila
    perlu). `deactivatePreview()` memanggil `stopPreview()`. Keduanya
    diserialisasi lewat antrean operasi (Future chain) + generation agar
    `deactivate` yang dipanggil saat `activate` masih berjalan menunggu lalu
    menghentikan stream, tidak meninggalkan stream ON.
  - `capture()` dan `latestFrame()` mensyaratkan `_previewing`; error aktivasi
    disimpan di `_errorMessage` dan `_notifier.notify()`.
- **Orkestrasi fase**: `KioskServices` berlangganan `cubit.stream` dan
  menghitung kebutuhan preview dari fase: ON untuk `checkinReady`,
  `capturing`, `validating`; OFF untuk fase lain. Subscription dibatalkan di
  `dispose`. Saat `deactivate`, `FaceMonitor` sudah dihentikan oleh widget
  (`_LiveFaceBadge`/KioskShell) sebelum stream ditutup; `KioskServices` juga
  memastikan monitor tidak aktif.
- **Guard capture**: `KioskShell` meneruskan `cameraReady: isReady &&
  isPreviewing`; aksi Check In dinonaktifkan/disembunyikan sampai preview
  aktif. `retryCamera()` diperluas: jika device belum siap panggil
  initialize/retry; jika device siap tetapi preview gagal, panggil
  `activatePreview()` lagi tanpa membuka ulang USB.
- **ConfigPage**:
  - Pisahkan `_cameraFields` (`camera_index`, `camera_width`,
    `camera_height`) dan switch `camera_mirror` ke kartu baru **Kamera**
    (antara Basic dan Koneksi & Diagnostik) berisi field, switch, tombol
    **Preview Kamera**, dan catatan restart. Validasi field tetap lewat peta
    label gabungan. Jarak antar kartu 24px (`KioskSpacing.lg`).
  - `ConfigPage` menerima `CameraService? cameraService` dan
    `Future<void> Function()? onCameraRetry` dari `KioskShell` (null di test →
    tombol Preview Kamera disembunyikan).
  - Tombol membuka `showDialog` dengan `_CameraPreviewDialog` dibungkus
    `KioskTheme(mode: KioskTheme.modeOf(context))` (dialog route tidak mewarisi
    scope halaman). Dialog: judul, preview 4:3 `BoxFit.contain` dari
    `cameraService.buildPreview()` (dibungkus `ListenableBuilder`), status
    `Camera ready`/error `cameraService.errorMessage`, tombol **Coba lagi**
    (memanggil `onCameraRetry`) saat error, dan **Tutup**.
  - Saat dialog dibuka: `cameraService.activatePreview()`; saat dispose:
    `deactivatePreview()`. Jika ditutup sebelum aktivasi selesai, antrean
    operasi service memastikan stream langsung dihentikan.
- **Tema modal**: dibungkus `KioskTheme` eksplisit mengikuti mode aktif.
- **Pengujian**: widget test ConfigPage dengan fake `CameraService`:
  kartu Kamera terpisah (field kamera tidak ada di Basic), tombol membuka
  modal, `activatePreview` dipanggil saat buka, `deactivatePreview` saat tutup,
  state error menampilkan tombol Coba lagi; test jarak 4 kartu. Test unit
  helper/urutan operasi bila memungkinkan; uji hardware manual di Windows/Linux
  untuk stop/start preview berulang dan perilaku texture.

## Risks / Trade-offs

- [Sebagian UVC device memerlukan re-attach texture setelah stopPreview] →
  `activatePreview` memasang ulang `attachPreviewTexture(textureId, width,
  height)` sebelum `startPreview(mode)`; fallback `startPreviewAuto` bila
  gagal.
- [Stream start async bisa kalah cepat dengan reset/close] → serialisasi
  operasi preview + generation token; dokumen/spec mewajibkan stop setelah
  start selesai.
- [Tombol Check In sempat nonaktif sepersekian detik saat masuk checkinReady]
  → device sudah terbuka sehingga startPreview cepat; UI menampilkan status
  kamera.
- [Kamera masih dipegang aplikasi selama idle] → konsekuensi Opsi B yang
  diterima; Opsi C bisa dijadikan perubahan terpisah bila diperlukan.
