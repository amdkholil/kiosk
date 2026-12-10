# Spec Delta: manual-code-entry

## ADDED Requirements

### Requirement: Scanner serial memberi umpan balik resume

Saat scanner serial dikonfigurasi via `scanner_port`, kegagalan buka port saat resume (misal setelah halaman config ditutup) SHALL dicatat sebagai warning dengan nama port dan SHALL membuat status scanner tersedia untuk diagnosis; port yang gagal MUST NOT menghentikan alur kiosk.

#### Scenario: Resume gagal

- **WHEN** halaman config ditutup dan port serial gagal dibuka
- **THEN** warning berisi nama port dicatat dan kiosk tetap berjalan dengan input manual/HID

### Requirement: Batasan decoder serial didokumentasikan

Decoder serial SHALL menerima byte ASCII 32-126 dan terminator CR/LF; byte di luar rentang tersebut diabaikan dan buffer di-clear saat port di-stop agar scan terpotong tidak terbawa ke sesi berikutnya.

#### Scenario: Karakter non-ASCII

- **WHEN** scanner mengirim byte non-ASCII
- **THEN** byte tersebut diabaikan dan kode ASCII yang lengkap tetap diproses

#### Scenario: Stop membersihkan buffer

- **WHEN** port serial di-stop (misal halaman config dibuka)
- **THEN** buffer parsial dibuang
