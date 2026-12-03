# Design

## Context

Lihat `proposal.md` untuk motivasi. Kondisi saat ini yang membentuk desain:

- `KioskShell` memetakan setiap `KioskPhase` ke layar penuh terpisah (`IdleScreen`, `LoadingScreen`, `VerifyScreen`, `SuccessScreen`, `DeniedScreen`, `ErrorScreen`).
- `KioskCanvas` sudah memakai kanvas logis 768x1366 dengan `FittedBox(contain)`, dan `LiberationSans` sudah dibundel.
- `KioskMedia` memakai satu `Player` media_kit dengan `Media('asset:///assets/video/intro.mp4')`, mute, dan playlist loop.
- `welcome_video_path` sudah dibaca dan divalidasi `AppConfig`, tetapi nilainya tidak pernah diteruskan ke `KioskMedia`.
- `assets/logo_header.png` berada di root `assets/`, sedangkan `pubspec.yaml` hanya mendaftarkan `assets/icon.png` dan folder `assets/images/`, `assets/video/`, `assets/audio/`.
- Test UI masih berbasis paritas Qt: `ui_parity_test.dart`, `golden_parity_test.dart`, dan golden `home/verify/denied/error/canvas`.
- Struktur kode saat ini layer-first (`lib/domain`, `lib/data`, `lib/platform`, `lib/ui`), dan `lib/app.dart` merangkap composition root sekaligus widget tree.
- State UI memakai `ChangeNotifier` (`KioskController`, `KioskMedia`); `app.dart` mendeteksi perubahan fase secara manual lewat `_lastPhase` untuk memicu audio prompt.

## Goals / Non-Goals

**Goals:**
- Mengganti seluruh tampilan dengan desain dark amber tanpa mengubah alur domain (scan → verify → check-in/out).
- Menata ulang `lib/` menjadi struktur pragmatik feature-first agar batas modul UI, media, kamera, dan wajah jelas.
- Menyeragamkan state UI pada Cubit dengan snapshot immutable dan side effect terpusat di `BlocListener`.
- Menjadikan status loading/sukses/denied/error sebagai overlay di atas layar dasar.
- Memutar daftar video dari konfigurasi dengan dukungan aset, file lokal, dan HTTP, beserta fallback yang aman untuk kiosk.
- Mempertahankan area close transparan dan penerimaan input scanner yang sudah ada.

**Non-Goals:**
- Tidak mengubah kontrak CRM, face gate, QR input, atau installer.
- Tidak menambah pengaturan media lewat UI admin; konfigurasi tetap file JSON.
- Tidak menambahkan audio per slide atau kontrol volume.
- Tidak mengubah mekanisme fullscreen/window management.

## Decisions

### 1. Overlay tanpa mengubah state machine

`KioskShell` menghitung dua hal terpisah:

```
base screen  = phase == idle ? IdleScreen()
             : visitor != null ? VerifyScreen(visitor, aksi)
             : IdleScreen()

modal        = verifying|submitting -> Loading
             | success            -> Success
             | denied             -> Denied
             | error              -> Error
             | lainnya            -> tidak ada
```

`Stack` menumpuk `base`, lalu scrim 72% yang menyerap tap, lalu kartu modal, lalu hotspot close transparan di paling atas.

- Alternatif yang ditolak: menambah `backgroundPhase` ke `KioskStateMachine`. Itu mengubah domain dan seluruh test transisi hanya untuk kebutuhan presentasi.
- Konsekuensi: saat `submitting` setelah check-in, layar dasar masih menampilkan tombol `Check In`, tetapi tertutup scrim dan modal. Ini diterima karena modal memblokir interaksi.

### 2. Satu `Player`, timer per slide

`MediaCubit` (`Cubit<MediaState>`) memiliki satu `KioskPlayer` dan `Timer` untuk slide aktif.

```
slide aktif --duration_ms--> buka slide berikutnya --> poster slide baru
      ^                                                      |
      +----------------- gagal / timeout <-------------------+
```

- Alternatif playlist bawaan media_kit ditolak karena durasi per slide ditentukan konfigurasi, bukan durasi file, dan penanganan error per item lebih sulit.
- Timer tetap menjadi sumber kebenaran perpindahan slide; error pemutaran tidak menghentikan timer.
- Media selalu mute; audio prompt tetap memakai `Player` terpisah yang sudah ada.
- `MediaCubit.play()` melanjutkan slide terakhir; `BlocListener` pada `KioskCubit` memanggil `play()` saat fase idle dan `pause()` saat meninggalkan idle.

### 3. Normalisasi sumber media

| Nilai config | Media yang dibuka |
|---|---|
| `assets/video/a.mp4` | `asset:///assets/video/a.mp4` |
| `https://host/a.mp4` | tetap |
| `http://host/a.mp4` | tetap |
| `file:///D:/kiosk/a.mp4` | tetap |
| `D:\kiosk\a.mp4` / `/kiosk/a.mp4` | `file:///...` lewat `Uri.file` |

Path relatif non-aset ditolak saat validasi agar tidak bergantung working directory. `file://` dan path absolut dianggap wewenang admin kiosk.

### 4. Fallback berlapis

1. Slide punya `poster` → poster ditampilkan selama loading, saat transisi, dan saat video gagal.
2. Tanpa poster → latar gradient gelap dari token tema.
3. Semua slide gagal → latar statis; input scan tetap aktif.

Video HTTP yang gagal atau tidak selesai buffer dalam 5 detik dianggap gagal: poster tampil, lalu lanjut ke slide berikutnya (default yang dipilih; dapat diubah tanpa mengubah spec).

### 5. Konfigurasi `welcome_media`

- Array slide; `source` wajib; `poster`, `title`, `subtitle` opsional; `duration_ms` default 12000, minimum 3000.
- `welcome_media` tidak ada atau kosong → fallback ke `welcome_video_path` (dipertahankan minimal satu rilis, ditandai deprecated di docs).
- Error validasi menyebut `welcome_media[<index>].<field>`.
- Field asing tetap diabaikan sesuai requirement lama.

### 6. Layout tetap berbasis koordinat kanvas

Desain memakai koordinat 768x1366; implementasi memakai `Stack`/`Positioned` di atas `KioskCanvas` dengan konstanta layout dan token di satu tempat (`kiosk_canvas.dart` atau `design_tokens.dart`).

- Alasan: hasil visual paling dekat dengan FigCraft, mudah dibandingkan lewat golden, dan tidak perlu mensimulasikan auto layout.
- Alternatif `Column`/`Flex` ditolak karena memperbesar risiko selisih dengan desain pada layar kiosk fixed-size.

### 7. Aset dan tipografi

- `assets/logo_header.png` ditambahkan eksplisit ke `pubspec.yaml`.
- `KioskVideoPoster` dipertahankan sebagai fallback dan poster slide pertama.
- QR pada desain adalah ilustrasi dekoratif; aset `qrcode.png` lama tidak wajib dipakai di kartu scan, tetapi scanner HID tetap berfungsi seperti sekarang.

### 8. Test dan dokumentasi

- `app_config_test.dart`: array valid, fallback, skema ditolak, durasi minimum, pesan error berindeks.
- `bloc_test`: 12 skenario `KioskController` lama dipindahkan ke `KioskCubit` dengan assert urutan state; `MediaCubit` diuji dengan `KioskPlayer` palsu.
- Widget test: base screen tetap ada saat modal tampil, scrim menyerap tap, jumlah dot = jumlah slide, tombol `Check In`/`Check Out` sesuai fase.
- Golden baru untuk idle, verify, loading, success, denied, error; golden lama dihapus/diganti.
- `docs/ui-parity.md` diganti `docs/ui-design.md` yang merujuk ke `design/README.md`.

### 9. Struktur folder pragmatik (feature-first)

**Prinsip**

- Feature-first: kode dikelompokkan per kemampuan (`kiosk`, `face`, `camera`, `media`), bukan per jenis layer global.
- Tiga lapisan per fitur: `domain` (entity, service, port), `data` (adapter I/O), `presentation` (widget/state UI). Folder hanya dibuat bila ada isinya.
- Aturan dependensi: `presentation` → `domain`, `data` → `domain`, `core` tidak mengimpor `features`. `domain` tidak mengimpor widget Flutter; `ChangeNotifier`/`Listenable` hanya untuk service infrastruktur seperti kamera, bukan state UI.
- Composition root tunggal di `bootstrap.dart`; injeksi lewat constructor. Tanpa get_it, riverpod, bloc, auto_route, atau code generation.
- Port di `domain` hanya untuk I/O yang perlu diganti saat test: `CameraService`, `FaceLandmarkDetector`, `CrmTransport`, `KioskPlayer`.
- Nama file `snake_case`, satu kelas publik utama per file, layar dipecah per bagian, target maksimal ~250 baris per file.
- Test mengikuti struktur `lib/` (`test/features/...`, `test/core/...`).

```
lib/
├── main.dart                  # entry: config, window, runApp
├── bootstrap.dart             # composition root: service + KioskApp
├── app.dart                   # MaterialApp + theme
├── core/
│   ├── async/  clock/  logging/
│   ├── config/
│   │   ├── app_config.dart
│   │   └── config_error_app.dart
│   └── ui/
│       ├── canvas/kiosk_canvas.dart
│       ├── theme/app_theme.dart
│       ├── theme/design_tokens.dart
│       └── widgets/           # kiosk_button, kiosk_card, kiosk_modal, status_chip
├── features/
│   ├── kiosk/
│   │   ├── domain/            # visitor, kiosk_state_machine, qr_input_source
│   │   ├── data/crm/          # crm_api, crm_client, http_transport, dio_transport
│   │   └── presentation/
│   │       ├── kiosk_cubit.dart
│   │       ├── kiosk_state.dart
│   │       ├── kiosk_shell.dart
│   │       ├── idle/
│   │       ├── verify/
│   │       ├── modals/
│   │       └── widgets/       # hidden_code_input, visible_code_input
│   ├── face/
│   │   ├── domain/            # capture_flow, face_*, eye_visibility, multi_frame_gate
│   │   └── data/              # demo/tflite detector + runner
│   ├── camera/
│   │   ├── domain/            # camera_frame, camera_service
│   │   ├── data/              # demo/windows service, converter
│   │   └── presentation/      # camera preview widget
│   └── media/
│       ├── domain/            # welcome_media_item, kiosk_player
│       ├── data/              # media_kit_player, media_uri
│       └── presentation/      # media_cubit, media_state, video card, poster
```

**Pemetaan file lama → baru**

| Sekarang | Tujuan |
|---|---|
| `lib/core/*` | `lib/core/*` (tetap) |
| `lib/app.dart` | `lib/bootstrap.dart` + `lib/app.dart` |
| `lib/ui/app_theme.dart` | `lib/core/ui/theme/app_theme.dart` + `design_tokens.dart` |
| `lib/ui/design/kiosk_canvas.dart` | `lib/core/ui/canvas/kiosk_canvas.dart` |
| `lib/domain/checkin/kiosk_state.dart` | `lib/features/kiosk/domain/kiosk_state_machine.dart` |
| `lib/domain/checkin/kiosk_controller.dart` | `lib/features/kiosk/presentation/kiosk_cubit.dart` + `kiosk_state.dart` |
| `lib/domain/checkin/{visitor, ...}` | `lib/features/kiosk/domain/*` |
| `lib/data/crm/*` | `lib/features/kiosk/data/crm/*` |
| `lib/domain/qr/*` | `lib/features/kiosk/domain/qr_input_source.dart` |
| `lib/ui/kiosk_shell.dart` | `lib/features/kiosk/presentation/kiosk_shell.dart` |
| `lib/ui/screens/*` | `lib/features/kiosk/presentation/{idle,verify,modals}/` |
| `lib/ui/widgets/{hidden,visible}_code_input.dart` | `lib/features/kiosk/presentation/widgets/` |
| `lib/domain/face/*` | `lib/features/face/domain/*` |
| `lib/platform/face/*` | `lib/features/face/data/*` |
| `lib/platform/capture/capture_flow.dart` | `lib/features/face/domain/capture_flow.dart` |
| `lib/domain/camera/camera_frame.dart` | `lib/features/camera/domain/camera_frame.dart` |
| `lib/platform/camera/*` | `lib/features/camera/{domain,data}/*` |
| `lib/ui/widgets/kiosk_camera_preview.dart` | `lib/features/camera/presentation/` |
| `lib/platform/media/kiosk_media.dart` | `lib/features/media/data/media_kit_player.dart` + `presentation/media_cubit.dart` |
| `lib/ui/widgets/kiosk_video*.dart` | `lib/features/media/presentation/` |

`lib/ui/screens/result_screen.dart`, `lib/ui/widgets/welcome_media.dart`, dan `lib/ui/widgets/camera_preview.dart` tidak dipakai; hapus setelah `grep` memastikan tidak ada referensi.

**Alternatif yang ditolak**

- Mempertahankan layer-first: perubahan UI baru akan menambah impor lintas `ui/domain/platform`, dan batas modul media/kamera makin kabur.
- Clean architecture penuh dengan use case per interaksi: berlebihan untuk satu alur kiosk dengan empat fitur.
- Memecah ke beberapa package: tidak sepadan untuk satu aplikasi kiosk yang di-deploy sebagai satu binary.

### 10. State management: Cubit

- `KioskCubit extends Cubit<KioskState>` menggantikan `KioskController`. `KioskState` immutable dan memuat `phase`, `visitor`, `gateResult`, `errorMessage`, `awaitingOverride`, `pendingPhotoBase64`, `lastAction`, dan `successMessage`, dengan `copyWith` serta value equality.
- `KioskStateMachine` tetap murni di `domain`; Cubit memanggil `handle(event)` lalu `emit(state)` sehingga aturan transisi tidak pindah ke UI.
- Side effect dipusatkan di `BlocListener`: audio prompt, auto-capture 350 ms, dan auto-return. Ini menggantikan deteksi `_lastPhase` di `app.dart`.
- `MediaCubit extends Cubit<MediaState>` menangani slide aktif, status gagal, dan timer; `KioskPlayer` tetap port di `domain` dengan implementasi `MediaKitPlayer` di `data`.
- `CameraService` tetap berupa `Listenable` karena itu input infrastruktur berfrekuensi tinggi; tidak dibuat `CameraCubit`. Kesiapan kamera diteruskan ke state kiosk atau didengarkan di shell.
- `BlocProvider` dibuat di `bootstrap.dart` (composition root), bukan global. Widget test menyuntik cubit dengan fake service.
- `BlocObserver` diaktifkan hanya pada debug build untuk log transisi; tidak mencatat data pengunjung di produksi.
- Rebuild dibatasi: `BlocSelector` untuk memilih base screen/modal, `BlocBuilder` terpisah di kartu video.
- Alternatif ditolak: `ChangeNotifier` (field tersebar, side effect manual), Bloc dengan event class (boilerplate untuk alur linear), Riverpod (paradigma dan dependency baru tanpa kebutuhan multi-scope).

## Risks / Trade-offs

- **Video HTTP lambat/offline** → poster + timeout 5 detik + lanjut slide; log tanpa menghentikan kiosk.
- **Codec tidak didukung mpv di Windows** → diperlakukan sebagai media gagal; dokumentasikan codec yang didukung (H.264/AAC dalam MP4).
- **Transisi video hitam sesaat** → poster slide berikutnya sudah tampil di bawah lapisan video dengan fade 400 ms.
- **Refactor overlay meregresi alur** → test per fase (`verifying`, `capturing`, `validating`, `submitting`, `success`, `denied`, `error`) dan pertahankan hotspot close di lapisan teratas.
- **Golden rapuh antar mesin** → golden memakai poster statis dan font Liberation Sans yang dibundel; render ulang di CI Linux seperti sekarang.
- **Restrukturisasi folder menimbulkan diff besar dan konflik impor** → lakukan sebagai langkah pertama tanpa mengubah logika, jalankan `flutter analyze` + `flutter test` setelah setiap grup pemindahan, dan jangan mencampur dengan perubahan UI pada commit yang sama.
- **Migrasi ke Cubit berisiko mengubah perilaku alur** → port 12 test controller ke `bloc_test` lebih dulu dan pastikan urutan state sama sebelum UI baru disambungkan; cubit wajib `close()` dan membatalkan timer/`CancellationToken`.
- **Path Windows dengan backslash** → dukung `\` dan `/` saat normalisasi; pesan error menyebut path asli.

## Migration Plan

1. Restrukturisasi `lib/` ke feature-first dan pecah `app.dart` menjadi `bootstrap.dart` + `app.dart`, tanpa mengubah perilaku; jalankan seluruh test yang ada sebagai baseline.
2. Tambah dependency Cubit, ubah `KioskController` menjadi `KioskCubit` + `KioskState`, dan `KioskMedia` menjadi `MediaCubit`; port test ke `bloc_test` sebelum UI baru.
3. Tambah token/theme dan layout idle + verify, sambil mempertahankan screen lama di balik test sampai keduanya setara.
4. Pindahkan status ke modal overlay; hapus screen penuh yang tidak dipakai.
5. Tambah `welcome_media` + `MediaCubit`; sambungkan ke `bootstrap.dart`; perbarui tiga file config.
6. Perbarui test, golden, dan dokumentasi; hapus acuan paritas Qt.
7. Rollback: revert commit change ini. Config lama tetap valid karena `welcome_video_path` dipertahankan sebagai fallback.

## Open Questions

Tidak ada yang memblokir implementasi. Dua default yang dipilih dan dapat diubah tanpa mengubah spec: fallback `welcome_video_path` dipertahankan, dan video HTTP yang gagal otomatis dilewati setelah poster.
