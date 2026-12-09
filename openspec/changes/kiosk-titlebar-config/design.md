# Design

## Context

Lihat `proposal.md`. Kondisi saat ini:

- `WindowOptions` di `main.dart` memakai `TitleBarStyle.hidden`.
- Kiosk punya tombol close kustom di `KioskCanvas`.
- `AppConfig` sudah membaca `fullscreen` dan memakai parser boolean umum.
- Halaman config hanya memiliki section Basic setelah penghapusan Advanced.

## Goals / Non-Goals

**Goals:**

- Operator dapat memilih title bar bawaan OS hanya saat jendela tidak fullscreen.
- Perubahan tersimpan di config yang sama dengan pengaturan lain.
- Perilaku lama (tanpa title bar) tetap jadi default.

**Non-Goals:**

- Mengubah ukuran kanvas desain 768x1366.
- Mengganti tombol close kustom.
- Menerapkan perubahan tanpa restart.
- Menambahkan title bar saat fullscreen.

## Decisions

### D1. Field config baru

Tambahkan `title_bar_visible` ke `AppConfig`:

```dart
final bool titleBarVisible;
```

Default `false`. Parser memakai `_readBool` yang sudah ada, sehingga menerima
`true/false`, `1/0`, `"1"/"0"`, `"true"/"false"`.

### D2. Perilaku startup

Di `main.dart`, tentukan gaya jendela:

```dart
titleBarStyle: config.fullscreen || !config.titleBarVisible
    ? TitleBarStyle.hidden
    : TitleBarStyle.normal,
```

Fullscreen selalu menang. Untuk Windows/Linux, `window_manager` mendukung
kedua nilai tersebut. Jika `waitUntilReadyToShow` gagal, aplikasi tetap jalan
seperti perilaku saat ini.

### D3. Halaman config

Tambahkan satu switch pada section Basic:

```text
Show title bar
```

Switch ikut masuk patch `ConfigStore.save`. Karena sebagian besar config sudah
dibaca sekali saat startup, halaman config tetap menampilkan pesan restart
seperti biasa.

### D4. Test dan dokumentasi

- Test `AppConfig` untuk default dan parsing boolean.
- Widget test switch `config-title_bar_visible`.
- Test fungsi penentu `TitleBarStyle` bila diekstrak sebagai helper murni.
- `docs/config.md` dan `docs/installer.md` diperbarui.

## Risks / Trade-offs

- **Area konten berubah** → title bar OS mengurangi tinggi area Flutter; verifikasi kanvas 768x1366 di Windows.
- **Tombol close ganda** → tombol kustom tetap ada; ini disengaja agar perilaku lama tidak berubah.
- **Fullscreen** → title bar diabaikan saat fullscreen sesuai requirement.
- **Window manager gagal** → fallback ke proses startup saat ini; aplikasi tetap berjalan.
- **Config lama** → field baru opsional, tidak memerlukan migrasi file.

## Migration Plan

1. Tambahkan field/default/parser di `AppConfig`.
2. Ubah `main.dart` memakai helper gaya jendela.
3. Tambahkan switch di `ConfigPage` Basic.
4. Perbarui docs.
5. Tambahkan test config, helper, dan widget.
6. Rollback: hapus field, switch, dan kembalikan `TitleBarStyle.hidden`.

## Open Questions

Tidak ada.
