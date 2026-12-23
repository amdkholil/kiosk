# Spec Delta: kiosk-configuration

## ADDED Requirements

### Requirement: Default mode tema

Field `theme_mode` SHALL berupa string `dark` atau `light` dengan default `dark`; nilai lain SHALL ditolak dengan pesan yang menyebut `theme_mode`. Nilai tersimpan SHALL dipakai sebagai tema awal saat startup.

#### Scenario: Theme mode tidak diatur

- **WHEN** file config tidak memuat `theme_mode`
- **THEN** kiosk memakai tema gelap dan tetap startup normal

#### Scenario: Theme mode tidak valid

- **WHEN** `theme_mode` berisi selain `dark` atau `light`
- **THEN** konfigurasi ditolak dengan pesan yang menyebut `theme_mode`

#### Scenario: Theme mode tersimpan dipakai saat startup

- **WHEN** file config memuat `theme_mode` `light`
- **THEN** kiosk memulai dengan tema terang
