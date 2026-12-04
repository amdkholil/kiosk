# Spec Delta

## ADDED Requirements

### Requirement: Klasifikasi masker lower-face

Ketika model masker tersedia, kiosk SHALL mengklasifikasikan crop wajah ke kelas `Mask On`, `Mask Incorrect`, atau `No Mask`, lalu memetakan hasilnya ke `lowerFaceVisibility` 0.0, 0.3, dan 1.0 secara berurutan; klasifikasi dengan keyakinan rendah SHALL menghasilkan visibilitas tidak tersedia.

#### Scenario: Tidak memakai masker

- **WHEN** model mengklasifikasikan crop wajah sebagai `No Mask`
- **THEN** `lowerFaceVisibility` bernilai 1.0 dan kriteria lower face dapat lulus

#### Scenario: Masker menutup hidung dan mulut

- **WHEN** model mengklasifikasikan crop wajah sebagai `Mask On`
- **THEN** `lowerFaceVisibility` bernilai 0.0 dan kriteria lower face gagal

#### Scenario: Masker dipakai tidak benar

- **WHEN** model mengklasifikasikan crop wajah sebagai `Mask Incorrect`
- **THEN** `lowerFaceVisibility` bernilai 0.3 dan kriteria lower face memberi peringatan

#### Scenario: Keyakinan model rendah

- **WHEN** keyakinan klasifikasi masker berada di bawah ambang minimum
- **THEN** `lowerFaceVisibility` tidak tersedia dan gate memberi peringatan `Mask check is not available. Officer may continue.`
