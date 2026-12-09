# Spec Delta

## MODIFIED Requirements

### Requirement: Lokasi file konfigurasi

Kiosk SHALL menerima path melalui `KIOSK_CONFIG` bila diberikan. Tanpa `KIOSK_CONFIG`, kiosk SHALL memakai config perangkat dari file user-writable `%LOCALAPPDATA%\AREA31 Kiosk\kiosk_config.json` bila file tersebut ada, lalu fallback ke `config/kiosk_config.json` di working directory atau folder executable.

#### Scenario: Konfigurasi default

- **WHEN** kiosk dijalankan tanpa `KIOSK_CONFIG` dan file config user belum ada
- **THEN** kiosk membaca `config/kiosk_config.json` dari working directory atau folder executable sebagai seed awal

#### Scenario: Konfigurasi alternatif

- **WHEN** kiosk dijalankan dengan `KIOSK_CONFIG` yang menunjuk file lain
- **THEN** kiosk membaca file tersebut sebagai konfigurasi perangkat dan mengabaikan user config

#### Scenario: User config tersedia

- **WHEN** kiosk dijalankan tanpa `KIOSK_CONFIG` dan file config user ada serta valid
- **THEN** kiosk memakai file config user tersebut

#### Scenario: User config rusak

- **WHEN** file config user ada tetapi tidak dapat diparse atau tidak valid
- **THEN** kiosk menampilkan error konfigurasi dan MUST NOT diam-diam memakai seed executable
