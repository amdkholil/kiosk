# Spec Delta

## ADDED Requirements

### Requirement: Aksi batal pada layar verifikasi

Layar verifikasi SHALL menyediakan aksi sekunder `Cancel` yang terpisah dari CTA utama dan mengembalikan kiosk ke idle tanpa mengirim status ke CRM; aksi ini MUST tersembunyi saat capture, validasi, submit, atau modal status tampil.

#### Scenario: Pengunjung membatalkan verifikasi

- **WHEN** layar verifikasi menampilkan CTA dan pengunjung menekan `Cancel`
- **THEN** kiosk kembali ke layar idle, data pengunjung dibersihkan, dan tidak ada request status ke CRM

#### Scenario: Aksi utama tidak tersedia

- **WHEN** kiosk berada di fase capturing, validating, submitting, atau menampilkan modal status
- **THEN** tombol `Cancel` tidak ditampilkan

#### Scenario: Target sentuh dan hierarki

- **WHEN** tombol `Cancel` ditampilkan
- **THEN** tingginya minimal 56 px, bergaya sekunder (bukan CTA utama), dan berlabel jelas
