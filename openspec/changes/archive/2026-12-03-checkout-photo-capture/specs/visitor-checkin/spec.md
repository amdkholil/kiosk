# Spec Delta

## MODIFIED Requirements

### Requirement: Check-out mengirim status tanpa capture baru

Check Out SHALL masuk ke fase capture, mengambil satu foto baru, menjalankan gate visibilitas wajah, lalu mengirim status `out` dengan foto baru, `checkin_at` lama, dan `checkout_at` waktu UTC saat ini.

#### Scenario: Check Out berhasil

- **WHEN** pengunjung yang berstatus `in` menekan tombol Check Out dan foto baru lulus gate
- **THEN** kiosk mengirim status `out` dengan `photo_data` base64 foto baru, `checkin_at` lama, dan `checkout_at` baru

#### Scenario: Check Out memicu capture

- **WHEN** pengunjung menekan tombol Check Out
- **THEN** kiosk menampilkan preview kamera, mengambil tepat satu foto setelah sekitar 350 ms, lalu masuk ke validasi gate

#### Scenario: Gate checkout gagal

- **WHEN** foto checkout dinyatakan gagal dan tidak ada override
- **THEN** kiosk tidak mengirim status ke CRM dan kembali ke layar Check Out

#### Scenario: Gate checkout memberi peringatan

- **WHEN** foto checkout dinyatakan peringatan
- **THEN** kiosk menampilkan umpan balik, tombol coba lagi, dan tombol override tanpa mengirim status

#### Scenario: Override checkout

- **WHEN** petugas memilih override pada peringatan checkout
- **THEN** kiosk mengirim status `out` dengan foto baru yang sudah diambil
