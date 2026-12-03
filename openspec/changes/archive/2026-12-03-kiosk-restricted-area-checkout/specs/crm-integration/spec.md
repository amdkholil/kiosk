# Spec Delta

## ADDED Requirements

### Requirement: Checkout ditolak karena restricted area aktif

Saat CRM menolak pengiriman status checkout dengan HTTP 409 dan body JSON berisi `code` `active_restricted_area`, kiosk SHALL menampilkan pesan bahwa checkout diblokir karena visitor masih berada di restricted area, dan SHALL menyarankan checkout area terbatas atau menghubungi petugas.

#### Scenario: Checkout diblokir restricted area

- **WHEN** CRM mengembalikan HTTP 409 dengan `code` `active_restricted_area` saat checkout
- **THEN** kiosk menampilkan `Checkout blocked` dengan pesan `Visitor still has an active restricted area. Please check out the restricted area or contact the security officer.`

#### Scenario: 409 dengan kode lain

- **WHEN** CRM mengembalikan HTTP 409 tanpa kode `active_restricted_area`
- **THEN** kiosk memakai pemetaan error HTTP generik

#### Scenario: Body 409 bukan JSON

- **WHEN** CRM mengembalikan HTTP 409 dengan body yang bukan objek JSON
- **THEN** kiosk tetap menampilkan pemetaan error HTTP generik dan tidak crash
