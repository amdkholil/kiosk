# Spec Delta

## ADDED Requirements

### Requirement: Field camera_mirror

`camera_mirror` SHALL berupa field boolean opsional dengan default `false`.
Nilai `true` mengaktifkan mirroring preview kamera; field yang tidak ada
dimaknai `false`.

#### Scenario: Field tidak ada

- **WHEN** file config tidak memuat `camera_mirror`
- **THEN** kiosk memakai nilai `false`

#### Scenario: Field bernilai true

- **WHEN** file config memuat `camera_mirror` bernilai `true` atau `1`
- **THEN** kiosk memakai nilai `true`
