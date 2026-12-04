# Proposal

## Why

Live overlay saat ini menjalankan BlazeFace + EfficientNetB0 pada setiap tick. Di Windows, inferensi masker memblokir UI thread sehingga preview freeze dan box/badge tidak muncul. Masker tidak perlu diketahui terus-menerus; cukup dicek sekali saat pengunjung menekan Check In/Check Out, dengan opsi coba lagi atau override.

## What Changes

- Live monitor hanya memakai BlazeFace:
  - bounding box wajah langsung dari `FaceObservation.box`;
  - badge `NO FACE` / `FACE DETECTED`;
  - tidak ada inferensi masker di loop live.
- Pengecekan masker dipindahkan sepenuhnya ke capture gate saat tombol Check In/Check Out:
  - foto diambil seperti sekarang;
  - BlazeFace + mask classifier dijalankan sekali;
  - masker terdeteksi menjadi **warning**, bukan fail;
  - pengunjung dapat **Try Again** atau petugas dapat **Continue (Override)**.
- Face/eyes tetap dapat menggagalkan gate dan tetap memblokir upload.
- Perubahan ini menggantikan pipeline live pada change `live-face-overlay` yang belum diarsipkan; perubahan tersebut perlu direkonsiliasi saat diarsipkan.
- Model AIZOO dari spike `live-face-mask-aizoo` tidak dipakai pada tahap ini.

## Capabilities

### New Capabilities

- `live-face-detection`: deteksi wajah live memakai BlazeFace, bounding box, dan status `NO FACE`/`FACE DETECTED` tanpa inferensi masker.

### Modified Capabilities

- `face-visibility-gate`: masker yang terdeteksi menjadi peringatan yang dapat di-override, bukan kegagalan yang selalu memblokir.

## Impact

- **Code**: `FaceMonitor`, status live, `visibilityForMaskLabel`/policy, test terkait.
- **UI**: badge live menjadi `NO FACE`/`FACE DETECTED`; tombol override muncul untuk masker.
- **Models**: BlazeFace tetap dipakai; EfficientNetB0 hanya dipakai saat capture.
- **Performance**: loop live turun dari dua inferensi menjadi satu (~30 ms di Linux/Windows).
- **Specs**: capability baru `live-face-detection` dan perubahan `face-visibility-gate`.
- **Risks**: masker tidak terlihat saat live; harus dijelaskan lewat UI bahwa pemeriksaan dilakukan saat capture.
