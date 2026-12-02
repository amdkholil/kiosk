# Spec Delta

## ADDED Requirements

### Requirement: Icon window Linux

Di Linux, setelah window siap, kiosk SHALL memuat `assets/icon.png` sebagai icon window dan taskbar; kegagalan pemuatan icon MUST NOT menghentikan startup atau mengubah alur kiosk.

#### Scenario: Linux memuat icon aplikasi

- **WHEN** aplikasi dijalankan di Linux dan window sudah siap
- **THEN** kiosk memuat `assets/icon.png` dan menampilkannya sebagai icon window/taskbar

#### Scenario: Icon gagal dimuat

- **WHEN** file icon tidak dapat dibaca atau tidak didukung window manager
- **THEN** aplikasi tetap berjalan dan alur kiosk tidak terpengaruh

#### Scenario: Windows tidak berubah

- **WHEN** aplikasi dijalankan di Windows
- **THEN** kiosk tidak memakai jalur icon Linux dan tetap memakai icon executable yang sudah ada

### Requirement: Asset icon Linux dibundel

Build Linux SHALL menyertakan `assets/icon.png` di `data/flutter_assets/assets/icon.png` agar icon dapat dimuat relatif terhadap executable.

#### Scenario: Asset tersedia setelah build

- **WHEN** aplikasi Linux dibangun atau dijalankan
- **THEN** `assets/icon.png` tersedia di bundle `data/flutter_assets/assets/icon.png`

#### Scenario: Asset tidak terdaftar

- **WHEN** `assets/icon.png` tidak dideklarasikan sebagai asset Flutter
- **THEN** file tidak tersedia di bundle dan requirement ini tidak terpenuhi
