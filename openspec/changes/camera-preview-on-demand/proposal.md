# Proposal

## Why

Stream preview kamera saat ini berjalan terus sejak startup walau kiosk berada
di idle, checkout, atau halaman setting, sehingga CPU/USB stream dan indikator
kamera tetap aktif tanpa dipakai. Selain itu field kamera tercampur di kartu
Basic dan tidak ada cara cepat memeriksa tampilan kamera dari halaman setting
tanpa menunggu scan pengunjung.

## What Changes

- Menerapkan Opsi B pada lifecycle kamera: device USB tetap terbuka dan mode
  kamera tersimpan, tetapi **stream preview** hanya dinyalakan saat dibutuhkan
  (`activatePreview()` / `deactivatePreview()`) dan dihentikan saat idle,
  checkout, atau di luar layar yang membutuhkan kamera.
- Stream preview aktif hanya selama layar check-in (`checkinReady`,
  `capturing`, `validating`) dan selama modal **Preview Kamera** terbuka di
  halaman setting.
- Memisahkan konfigurasi kamera ke **kartu "Kamera" tersendiri** di halaman
  setting: `camera_index`, `camera_width`, `camera_height`, switch
  `camera_mirror`, tombol **Preview Kamera**, dan catatan bahwa perubahan
  berlaku setelah Simpan + Restart. Field kamera dihapus dari kartu Basic.
- Menambahkan **modal Preview Kamera** on-demand: preview 4:3 `contain` dari
  kamera aktif, status siap/error, tombol **Coba lagi** saat error, dan tombol
  **Tutup**; membuka modal mengaktifkan stream preview, menutup modal
  menghentikannya (dengan pengaman race start/stop).
- Menyesuaikan jarak antar kartu (24px) dan test widget/golden yang terdampak.

## Capabilities

### New Capabilities

- (tidak ada)

### Modified Capabilities

- `kiosk-runtime`: siklus hidup stream preview kamera menjadi on-demand
  (Option B) tanpa menutup device USB, termasuk pengamanan saat capture.
- `kiosk-config-editor`: kartu Kamera tersendiri dan tombol/modal Preview
  Kamera di halaman konfigurasi.

## Impact

- `lib/features/camera/data/uvc_camera_service.dart` dan kontrak terkait
  kamera.
- `lib/bootstrap.dart`, `lib/features/kiosk/presentation/kiosk_shell.dart`.
- `lib/features/kiosk/presentation/config/config_page.dart`.
- Test layanan/config page/shell dan golden halaman config bila ada.
