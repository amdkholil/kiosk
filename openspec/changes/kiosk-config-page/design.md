# Design

## Context

Lihat `proposal.md`. Kondisi saat ini:

- `AppConfig.loadFromFile` membaca satu path yang ditentukan `main.dart`.
- Installer menulis config ke `Program Files`, yang tidak selalu writable oleh user kiosk.
- `KioskServices` membuat service dari config immutable saat startup; sebagian besar perubahan perlu restart.
- Jam di layar idle adalah `_Clock` di dalam `IdleScreen`.
- Scanner serial dan input HID/manual aktif di idle; media carousel diputar saat idle.

## Goals / Non-Goals

**Goals:**

- Operator dapat membuka halaman config penuh dari idle tanpa file manager.
- Config hasil edit tersimpan di path yang writable dan tidak tertimpa upgrade installer.
- Penyimpanan valid, atomik, dan dapat dibatalkan.
- Scanner dan media tidak mengganggu input saat config terbuka.

**Non-Goals:**

- PIN/admin login; gesture bukan mekanisme autentikasi.
- Edit `welcome_media`, path model TFLite, atau struktur JSON bebas.
- Apply config tanpa restart.
- Mobile/web; target Linux dan Windows desktop.

## Decisions

### D1. Urutan sumber config

`ConfigLocator` menentukan path:

```text
KIOSK_CONFIG (eksplisit)
  -> %LOCALAPPDATA%/AREA31 Kiosk/kiosk_config.json
  -> <working dir>/config/kiosk_config.json
  -> <exe dir>/config/kiosk_config.json
```

File explicit `KIOSK_CONFIG` dipakai untuk baca dan tulis. Tanpa env, file user dipakai jika ada. File exe tetap seed dari installer.

### D2. Simpan JSON mentah, bukan serialisasi model

`ConfigStore` memuat JSON sebagai `Map<String, dynamic>`, menerapkan perubahan field, lalu memvalidasi dengan `AppConfig.fromJson(map)`. Pendekatan ini:

- menjaga field yang tidak diedit (mis. `welcome_media`, thresholds);
- tidak perlu menambahkan `toJson` lengkap ke `AppConfig`;
- memakai validator yang sudah ada.

Sebelum tulis:

1. backup file lama ke `kiosk_config.json.bak`;
2. tulis `kiosk_config.json.tmp`;
3. `rename` ke path akhir;
4. hapus temp jika gagal.

### D3. Halaman config sebagai route penuh

`IdleScreen` menerima `onOpenConfig`. `KioskShell` mendorong `ConfigPage` lewat `Navigator.of(context).push(MaterialPageRoute(...))`, bukan `showDialog`.

`KioskServices` menyimpan `ValueNotifier<bool> configOpen`. Saat route dibuka:

- `configOpen.value = true`;
- `media.pause()`;
- langganan serial di-pause dan `SerialQrInputSource.stop()` bila perlu;
- input HID/manual disembunyikan melalui `ValueListenableBuilder`.

Saat route ditutup, semua dilepaskan/dilanjutkan.

### D4. Gesture 10 tap

`_Clock` dibungkus `GestureDetector`. Implementasi memakai `DateTime Function()` yang bisa disuntik untuk test.

```text
if lastTap == null || now - lastTap > 400ms:
    count = 1
else:
    count++
lastTap = now
if count >= 10:
    reset
    onOpenConfig()
```

Timer 400ms juga dipakai untuk mereset hitungan bila tidak ada tap lanjutan. Gesture hanya aktif di idle.

### D5. Field dan validasi

Basic:

- `crm_base_url`, `username`, `password`;
- `scanner_port`, `scanner_baud_rate`;
- `camera_index`, `camera_width`, `camera_height`;
- `fullscreen`, `manual_entry_enabled`, `manual_entry_visible`;
- `idle_timeout_ms`.

Advanced:

- `shadow_mode`, `notifications_enabled`;
- `request_timeout_ms`, `max_get_retries`;
- `face_thresholds.*`, `validation_window_ms`, `min_validation_frames`, `pass_ratio`.

Password ditampilkan tersembunyi dengan opsi reveal. Validasi memakai `AppConfig.fromJson` dan pesan error ditampilkan dekat field bila memungkinkan, atau ringkasan error di bawah form.

### D6. Restart sekarang

Tombol **Restart Now** aktif hanya setelah save berhasil. Implementasi:

```dart
Process.start(
  Platform.resolvedExecutable,
  const <String>[],
  workingDirectory: Directory(Platform.resolvedExecutable).parent.path,
  mode: ProcessStartMode.detached,
);
exit(0);
```

Perilaku ini perlu diuji khusus pada Windows shortcut/autostart. Jika restart gagal, pengguna diminta restart manual.

## Risks / Trade-offs

- **Gesture bukan security** → halaman config dapat dibuka siapa pun yang tahu gesture; kontrol akses fisik tetap diperlukan.
- **Restart process** → bisa gagal bila executable terkunci; fallback pesan restart manual.
- **Program Files config** → `KIOSK_CONFIG` eksplisit ke path tersebut tetap bisa gagal save; error ditampilkan.
- **Config user vs installer** → installer tetap menimpa seed exe; user config dipertahankan karena precedence lebih tinggi.
- **Validasi seluruh field** → satu field invalid membatalkan seluruh save; config lama tetap utuh.
- **Scanner pause** → serial device bisa membutuhkan `stop`/`start`, bukan hanya pause subscription; lifecycle harus diuji.

## Migration Plan

1. Tambahkan `ConfigLocator`, `ConfigStore`, dan ubah `main.dart` memakainya.
2. Tambahkan halaman config dan gesture clock.
3. Wire pause/resume di `KioskServices`/`KioskShell`.
4. Tambahkan test locator, store, gesture, halaman, dan pause.
5. Uji Windows: save, restart, scanner serial/HID, video, upgrade installer.
6. Rollback: hapus route/gesture; loader dengan precedence user config bisa tetap dipertahankan atau dikembalikan ke path lama.

## Open Questions

Tidak ada. Keputusan user: opsi A, tombol restart, scanner dan video di-pause, halaman penuh.
