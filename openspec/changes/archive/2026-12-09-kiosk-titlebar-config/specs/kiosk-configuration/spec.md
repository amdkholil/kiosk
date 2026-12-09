# Spec Delta

## ADDED Requirements

### Requirement: Default title bar

`title_bar_visible` SHALL berupa field boolean opsional dengan nilai default `false`. Bootstrap SHALL bisa membaca konfigurasi lama yang tidak memuat field ini tanpa error.

#### Scenario: Config minimal

- **WHEN** file config tidak memuat `title_bar_visible`
- **THEN** kiosk memakai nilai default `false` dan tetap startup normal

#### Scenario: Nilai boolean diterima

- **WHEN** `title_bar_visible` berisi salah satu nilai boolean yang didukung konfigurasi
- **THEN** kiosk memetakannya menjadi nilai boolean yang sesuai
