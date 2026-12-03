# Spec Delta

## ADDED Requirements

### Requirement: Header JSON pada permintaan CRM

Setiap permintaan HTTP ke CRM SHALL mengirim `Accept: application/json` dan `X-Requested-With: XMLHttpRequest`; default diterapkan lapisan transport dan MUST dapat ditimpa pemanggil. PUT status tetap memakai `application/x-www-form-urlencoded`.

#### Scenario: GET detail pengunjung

- **WHEN** kiosk meminta detail pengunjung ke CRM
- **THEN** permintaan membawa `Accept: application/json` dan `X-Requested-With: XMLHttpRequest`

#### Scenario: PUT status

- **WHEN** kiosk mengirim status check-in atau check-out
- **THEN** permintaan membawa kedua header tersebut dan body tetap form-urlencoded

#### Scenario: GET diulang

- **WHEN** GET detail gagal karena transport lalu dicoba ulang
- **THEN** setiap percobaan membawa kedua header tersebut

#### Scenario: Pemanggil menimpa Accept

- **WHEN** pemanggil memberikan header `Accept` sendiri
- **THEN** nilai dari pemanggil yang dikirim, bukan default transport
