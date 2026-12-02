# windows-installer Specification

## Purpose

Mendefinisikan pembuatan installer Windows, wizard konfigurasi, perilaku install, upgrade, dan uninstall, shortcut, autostart, serta artifact distribusi.

## Requirements

### Requirement: Build dan artifact Windows

Workflow Windows SHALL berjalan di `windows-2022` dengan Flutter 3.32.8, membangun release, memverifikasi DLL TFLite dan runtime Visual C++, lalu menghasilkan installer dan portable zip.

#### Scenario: Build sukses

- **WHEN** workflow Windows dijalankan
- **THEN** artifact `AREA31-Kiosk-Setup-<versi>.exe` dan `kiosk-windows-portable.zip` dihasilkan

#### Scenario: DLL TFLite hilang

- **WHEN** `blobs/libtensorflowlite_c-win.dll` tidak ikut ke folder release
- **THEN** workflow gagal sebelum installer dibuat

### Requirement: Versi dari pubspec

Versi installer dan nama artifact SHALL diambil dari `pubspec.yaml`; versi `1.0.0+1` SHALL menjadi versi aplikasi `1.0.0` dan build `1`.

#### Scenario: Versi pubspec berubah

- **WHEN** `pubspec.yaml` memuat `version: 2.3.4+5`
- **THEN** installer diberi nama `AREA31-Kiosk-Setup-2.3.4.exe` dan metadata build memakai `5`

### Requirement: Instalasi per-machine

Installer SHALL memasang aplikasi di `C:\Program Files\AREA31 Kiosk`, memerlukan hak administrator, dan hanya mendukung Windows x64.

#### Scenario: Instalasi normal

- **WHEN** installer dijalankan dengan hak administrator di Windows x64
- **THEN** aplikasi terpasang di folder `AREA31 Kiosk` dan dapat dijalankan

#### Scenario: Hak administrator tidak tersedia

- **WHEN** installer dijalankan tanpa hak administrator
- **THEN** Windows meminta elevasi sebelum instalasi dilanjutkan

### Requirement: Field wizard konfigurasi

Wizard SHALL menanyakan `crm_base_url` yang wajib diawali `http://` atau `https://`, `username` dan `password` yang harus berpasangan, `scanner_port`, `camera_index` berupa angka 0 atau lebih, `fullscreen`, `manual_entry_enabled`, dan `manual_entry_visible`; field lain memakai default aplikasi.

#### Scenario: URL tidak valid

- **WHEN** pengguna mengisi URL tanpa awalan `http://` atau `https://`
- **THEN** wizard menolak halaman dan meminta URL diperbaiki

#### Scenario: Kredensial tidak berpasangan

- **WHEN** pengguna mengisi username tanpa password atau sebaliknya
- **THEN** wizard menolak halaman dan menampilkan pesan kesalahan

#### Scenario: Camera index negatif

- **WHEN** pengguna mengisi camera index kurang dari 0 atau bukan angka
- **THEN** wizard menolak halaman

#### Scenario: Opsi default

- **WHEN** wizard pertama kali dibuka tanpa config lama
- **THEN** fullscreen dan input manual aktif, input terlihat nonaktif, dan camera index bernilai 0

### Requirement: Penulisan config saat instalasi

Install dan upgrade SHALL menulis ulang `config/kiosk_config.json` di folder aplikasi dari nilai wizard; file config nyata MUST NOT dibundel dalam build.

#### Scenario: Instalasi baru

- **WHEN** instalasi selesai
- **THEN** `config/kiosk_config.json` berisi nilai wizard dan aplikasi dapat membacanya

#### Scenario: Build tanpa kredensial

- **WHEN** folder release atau artifact diperiksa
- **THEN** hanya `kiosk_config.example.json` dan README config yang ada, bukan config nyata

### Requirement: Prefill saat upgrade

Upgrade SHALL membaca config lama untuk mengisi wizard; jika config lama tidak terbaca, installer SHALL menampilkan peringatan dan meminta konfirmasi sebelum menimpa.

#### Scenario: Config lama valid

- **WHEN** upgrade dijalankan dan config lama dapat dibaca
- **THEN** wizard terisi dengan nilai lama sebelum pengguna menyelesaikan instalasi

#### Scenario: Config lama rusak

- **WHEN** config lama bukan JSON yang valid
- **THEN** installer menampilkan peringatan dan meminta konfirmasi sebelum mengganti config

#### Scenario: Field debug dipertahankan

- **WHEN** config lama memuat `manual_entry_visible=true`
- **THEN** wizard dan config hasil upgrade mempertahankan nilai tersebut

### Requirement: Config ditulis ulang secara utuh

Installer SHALL menulis config baru dari field yang didukung dan MUST NOT mempertahankan field lama yang tidak dikenal.

#### Scenario: Config lama memiliki field tambahan

- **WHEN** config lama memuat field yang tidak dikenal installer
- **THEN** config hasil instalasi tidak lagi memuat field tersebut

### Requirement: Uninstall bersih

Uninstaller SHALL menghapus aplikasi, shortcut, entri startup, dan config perangkat.

#### Scenario: Aplikasi di-uninstall

- **WHEN** pengguna menjalankan uninstaller
- **THEN** folder aplikasi, shortcut, entri startup, dan `config/kiosk_config.json` dihapus

### Requirement: Shortcut dan autostart

Installer SHALL membuat shortcut Start Menu dan shortcut startup opsional yang tercentang secara default; installer MUST NOT membuat shortcut desktop.

#### Scenario: Instalasi dengan autostart

- **WHEN** opsi autostart dibiarkan tercentang
- **THEN** shortcut startup dibuat dan kiosk berjalan otomatis setelah pengguna login

#### Scenario: Instalasi tanpa autostart

- **WHEN** opsi autostart dilepas
- **THEN** shortcut startup tidak dibuat

### Requirement: Portable zip

Portable zip SHALL berisi aplikasi tanpa installer dan hanya config contoh; pengguna harus menyalin `kiosk_config.example.json` menjadi `kiosk_config.json` dan mengeditnya; portable MUST NOT membuat shortcut atau autostart.

#### Scenario: Menjalankan portable

- **WHEN** pengguna mengekstrak zip, menyalin config contoh, mengisi nilainya, dan menjalankan executable
- **THEN** kiosk berjalan tanpa instalasi dan tanpa mengubah sistem

### Requirement: Artifact tanpa kredensial

Artifact publik MUST NOT memuat kredensial nyata atau `kiosk_config.json`; artifact hanya boleh memuat config contoh dan dokumentasi konfigurasi.

#### Scenario: Artifact diperiksa

- **WHEN** isi installer atau portable zip diperiksa
- **THEN** tidak ada kredensial perangkat dan tidak ada config nyata

### Requirement: Helper konfigurasi installer

Helper konfigurasi SHALL membaca dan menulis field wizard, mempertahankan `manual_entry_visible`, dan menolak config hilang atau JSON rusak dengan kode keluar non-zero tanpa menimpa config.

#### Scenario: Round-trip config

- **WHEN** helper membaca config lalu menulisnya kembali
- **THEN** nilai `crm_base_url`, kredensial, scanner port, camera index, fullscreen, input manual, dan input terlihat tetap sesuai

#### Scenario: Config hilang

- **WHEN** helper membaca config yang tidak ada
- **THEN** helper keluar dengan kode non-zero dan tidak membuat config baru

#### Scenario: JSON rusak

- **WHEN** helper membaca config dengan JSON tidak valid
- **THEN** helper keluar dengan kode non-zero dan tidak menimpa file

### Requirement: Runtime Visual C++ app-local

Installer dan portable SHALL membawa DLL runtime Visual C++ di samping executable sehingga tidak memerlukan redistributable terpisah.

#### Scenario: PC tanpa redistributable

- **WHEN** aplikasi dijalankan di PC yang belum memiliki Visual C++ Redistributable
- **THEN** aplikasi tetap start karena DLL runtime tersedia di folder aplikasi
