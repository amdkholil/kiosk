# Spec Delta: kiosk-ui

## MODIFIED Requirements

### Requirement: Keterbacaan dan target sentuh

Teks isi pada layar kiosk SHALL memiliki rasio kontras sekurang-kurangnya 4.5:1 terhadap latarnya di kedua tema (gelap dan terang), kontrol interaktif sekurang-kurangnya 3:1, dan setiap target sentuh SHALL berukuran sekurang-kurangnya 56x56 pada kanvas 768x1366. Teks aksen kecil di tema terang SHALL memakai amber-800, bukan amber-600.

#### Scenario: Teks sekunder

- **WHEN** teks sekunder ditampilkan di atas permukaan kartu
- **THEN** rasio kontrasnya minimal 4.5:1

#### Scenario: Tombol aksi

- **WHEN** tombol check-in atau check-out ditampilkan
- **THEN** area sentuhnya minimal 56x56 dan labelnya terbaca tanpa mengandalkan warna saja

#### Scenario: Tema terang

- **WHEN** tema terang aktif
- **THEN** teks isi, sekunder, dan redup memenuhi 4.5:1 terhadap permukaan terang dan divider tetap terlihat

#### Scenario: Saklar tema di header idle

- **WHEN** layar idle tampil
- **THEN** ada tombol saklar (visual sekecil font jam, area sentuh 56px) di kiri jam dengan ikon bulan/matahari sesuai tema aktif
