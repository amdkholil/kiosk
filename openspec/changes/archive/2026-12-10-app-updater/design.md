# Design

## Context

Lihat `proposal.md`. Bahan yang dipakai ulang: artifact setup exe + portable zip di GitHub Releases, `package_info_plus` untuk versi berjalan, `KioskServices` sebagai composition root, pola `KioskShell` untuk retry kamera (listen + tombol aksi), dan `CarouselDownloader` sebagai contoh download via Dio.

## Goals / Non-Goals

Goals: cek manual → download → verifikasi → luncurkan installer → exit; semua dari section Config.
Non-Goals: silent auto-update; update Linux (tombol nonaktif); ganti installer Inno; kredensial GitHub (API publik, rate limit 60/jam cukup untuk tombol manual).

## Decisions

1. Fitur baru `lib/features/updater/`: domain (`AppVersion` compare semver, `UpdateStatus` state machine: idle/checking/available/downloading/ready/failed), data (`GithubReleasesClient` via Dio GET `repos/{owner}/{repo}/releases/latest` + asset setup exe + `.sha256`, `UpdateDownloader` ke `%TEMP%`, `UpdateLauncher` via `Process.start` detached), presentation (state di `ConfigPage`, tanpa Cubit baru — cukup state lokal seperti save flow yang ada).
2. Repo/owner tidak di-hardcode di kode: dari config (`update_repo`, default repo rilis saat ini) agar fork/testing bisa arahkan ke repo lain. Timeout 15s; tanpa retry otomatis (tombol bisa ditekan ulang).
3. Verifikasi SHA256 di main isolate (file puluhan–ratusan MB? hash streaming, baca bertahap — tidak dimuat sekaligus ke RAM).
4. Peluncuran: `Process.start(setupExe, [], mode: detached)` lalu `exit(0)`, pola sama dengan `_restartApp` di bootstrap (sudah terbukti). Tidak menunggu hasil installer; hasil instalasi = tanggung jawab wizard.
5. CI: workflow publish `AREA31-Kiosk-Setup-<versi>.exe.sha256` (satu baris `<hash>  <nama-file>`) di samping exe; updater parse format itu.
6. ConfigPage: section di bawah Basic, di atas tombol Simpan; versi berjalan via `PackageInfo.fromPlatform()` sekali saat init.

## Risks / Trade-offs

- [API publik rate-limit] → cek manual saja, tidak ada polling; pesan gagal jelas bila 403 rate limit.
- [UAC dibatalkan] → app sudah exit; operator buka manual. Diterima: eksplisit di spec.
- [Download besar + kiosk dipakai] → hanya dari halaman config (di luar alur tamu); file ke %TEMP%, bukan folder app.
- [SmartScreen/AV] → sama seperti instal manual hari ini; checksum + sumber resmi sebagai mitigasi dokumentatif.

## Migration Plan

- Rollback: hapus section + fitur (config lama tetap valid; field baru opsional). Tidak ada migrasi DB/config wajib.
