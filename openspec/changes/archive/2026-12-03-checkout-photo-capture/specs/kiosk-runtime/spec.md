# Spec Delta

## ADDED Requirements

### Requirement: Capture otomatis saat check-out

Setelah Check Out, kiosk SHALL mengambil tepat satu foto JPEG setelah sekitar 350 ms, mengonversinya ke grayscale, menjalankan deteksi wajah, lalu menyerahkan hasilnya ke validasi gate sebelum mengirim status ke CRM.

#### Scenario: Capture checkout berhasil

- **WHEN** fase capture checkout dimulai
- **THEN** kiosk mengambil satu foto, mengonversinya ke grayscale, mendeteksi wajah, dan masuk ke validasi

#### Scenario: Capture checkout tidak diulang otomatis

- **WHEN** pengunjung tidak menekan Check Out lagi setelah capture pertama
- **THEN** kiosk tidak mengambil foto tambahan

#### Scenario: Capture checkout gagal

- **WHEN** kamera atau detektor gagal saat capture checkout
- **THEN** kiosk menampilkan layar error dan tidak mengirim status ke CRM
