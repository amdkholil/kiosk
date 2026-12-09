# Proposal

## Why

Kiosk saat ini selalu memakai jendela tanpa title bar. Beberapa lokasi ingin tetap memiliki title bar bawaan OS saat tidak fullscreen untuk memudahkan identifikasi dan penutupan jendela, tetapi tidak semua lokasi menginginkannya.

## What Changes

- Menambahkan field config opsional `title_bar_visible` dengan default `false`.
- Jika `fullscreen=true`, title bar tetap disembunyikan terlepas dari nilai field baru.
- Jika `fullscreen=false` dan `title_bar_visible=true`, kiosk memakai `TitleBarStyle.normal`.
- Halaman config menampilkan satu switch **Show title bar** di section Basic.
- Perubahan berlaku setelah restart aplikasi.
- Tidak mengubah tombol close kustom di kanvas kiosk.

## Capabilities

### New Capabilities

Tidak ada.

### Modified Capabilities

- `kiosk-configuration`: field opsional baru dan nilai defaultnya.
- `kiosk-runtime`: perilaku mode jendela saat `title_bar_visible` diaktifkan.

## Impact

- **Code**: `AppConfig`, `main.dart`, `ConfigPage`, test config/widget.
- **UI**: switch baru pada halaman config Basic; title bar OS muncul hanya saat diaktifkan dan tidak fullscreen.
- **Docs**: `docs/config.md`.
- **Risks**: title bar OS dapat mengubah ukuran area kontenflutter; perlu verifikasi kanvas 768x1366 di Windows dan Linux.
