# Arsitektur

Kiosk memakai struktur **feature-first** yang pragmatis: kode dikelompokkan per
kemampuan, dengan lapisan tipis di dalam tiap fitur. Tidak ada service locator,
code generation, atau package state management selain Cubit.

## Prinsip

- **Feature-first.** `lib/features/<fitur>` memiliki kode fitur itu; `lib/core`
  hanya berisi hal yang dipakai lintas fitur.
- **Tiga lapisan per fitur.**
  - `domain`: entity, aturan, service murni, dan port (interface) untuk I/O.
  - `data`: adapter I/O (HTTP, kamera, TFLite, media_kit).
  - `presentation`: widget, Cubit, dan state UI.
- **Aturan dependensi.** `presentation → domain`, `data → domain`, `core` tidak
  mengimpor `features`. Domain tidak mengimpor widget Flutter.
- **Composition root tunggal.** `lib/bootstrap.dart` merakit seluruh service dari
  `AppConfig`; widget menerima dependensi lewat constructor.
- **State UI.** Cubit + state immutable. Modal diturunkan dari `phase`, bukan
  state terpisah.
- **Port hanya di batas I/O** yang perlu diganti saat test: `CameraService`,
  `FaceLandmarkDetector`, `CrmTransport`, `KioskPlayer`.
- **Satu kelas publik utama per file**, `snake_case`, target ±250 baris.

## Struktur

```
lib/
├── main.dart                  # baca config, atur window, runApp
├── bootstrap.dart             # composition root + lifecycle service
├── app.dart                   # MaterialApp + theme + ConfigErrorApp
├── core/
│   ├── async/  clock/  logging/
│   ├── config/                # AppConfig
│   └── ui/
│       ├── canvas/            # KioskCanvas 768x1366
│       ├── theme/             # AppTheme, design tokens
│       └── widgets/           # tombol, kartu, modal, chip
└── features/
    ├── kiosk/
    │   ├── domain/            # visitor, state machine, QR input
    │   ├── data/crm/          # CRM API + transport
    │   └── presentation/      # cubit, shell, idle, verify, modals
    ├── face/
    │   ├── domain/            # gate, visibility, capture flow
    │   └── data/              # TFLite + demo detector
    ├── camera/
    │   ├── domain/            # camera service + frame
    │   ├── data/              # Windows + demo camera
    │   └── presentation/      # preview widget
    └── media/
        ├── domain/            # media item, player port
        ├── data/              # media_kit adapter, URI normalizer
        └── presentation/      # cubit, video card, poster
```

## Pemetaan dari struktur lama

| Lama | Baru |
|---|---|
| `lib/ui/app_theme.dart` | `lib/core/ui/theme/app_theme.dart` |
| `lib/ui/design/kiosk_canvas.dart` | `lib/core/ui/canvas/kiosk_canvas.dart` |
| `lib/ui/kiosk_shell.dart` | `lib/features/kiosk/presentation/kiosk_shell.dart` |
| `lib/ui/screens/*` | `lib/features/kiosk/presentation/{idle,verify,modals}` |
| `lib/ui/widgets/{hidden,visible}_code_input.dart` | `lib/features/kiosk/presentation/widgets/` |
| `lib/domain/checkin/*` | `lib/features/kiosk/domain/*` |
| `lib/data/crm/*` | `lib/features/kiosk/data/crm/*` |
| `lib/domain/qr/*` | `lib/features/kiosk/domain/qr_input_source.dart` |
| `lib/domain/face/*` | `lib/features/face/domain/*` |
| `lib/platform/face/*` | `lib/features/face/data/*` |
| `lib/platform/capture/capture_flow.dart` | `lib/features/face/domain/capture_flow.dart` |
| `lib/domain/camera/camera_frame.dart` | `lib/features/camera/domain/camera_frame.dart` |
| `lib/platform/camera/camera_service.dart` | `lib/features/camera/domain/camera_service.dart` |
| `lib/platform/camera/*` lainnya | `lib/features/camera/data/*` |
| `lib/ui/widgets/kiosk_camera_preview.dart` | `lib/features/camera/presentation/` |
| `lib/platform/media/kiosk_media.dart` | `lib/features/media/data/media_kit_player.dart` |
| `lib/ui/widgets/kiosk_video*.dart` | `lib/features/media/presentation/` |
| `lib/app.dart` (service + tree) | `lib/bootstrap.dart` + `lib/app.dart` |

Folder lama (`lib/ui`, `lib/domain`, `lib/data`, `lib/platform`) tidak dipakai
lagi; jangan menambah file baru di sana.

## Alur dependensi

```
        main.dart
            |
      bootstrap.dart  (merakit service)
            |
        app.dart ──> presentation (Cubit + widget)
                         |            |
                       domain <──── data
                         ^
                       core
```

## Test

Test mengikuti struktur `lib/`:

```
test/
├── core/                     # config, clock, logging
├── features/kiosk/           # domain, data/crm, presentation
├── features/face/            # domain, data
├── features/camera/          # data
└── integration/              # alur end-to-end
```

Golden image berada di `test/features/kiosk/presentation/goldens/` dan dipanggil
relatif dari test layar.
