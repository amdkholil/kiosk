# Spec Delta: kiosk-carousel

## MODIFIED Requirements

### Requirement: Jadwal sinkronisasi per jam

Kiosk SHALL menjalankan sinkronisasi saat startup dan setiap awal jam dinding berikutnya. Sync background MUST NOT menghentikan slide aktif; jika item aktif masih ada, pemutaran SHALL dilanjutkan.

#### Scenario: Startup

- **WHEN** aplikasi selesai memuat cache
- **THEN** kiosk memulai sinkronisasi carousel di background

#### Scenario: Awal jam berikutnya

- **WHEN** waktu perangkat mencapai awal jam berikutnya
- **THEN** kiosk menjalankan sinkronisasi lagi tanpa menghentikan slide yang sedang tampil

#### Scenario: Perangkat tidur atau timer tertunda

- **WHEN** sinkronisasi terjadwal terlewat karena perangkat tidak aktif
- **THEN** kiosk menjalankan sinkronisasi pada kesempatan berikutnya tanpa menunggu satu jam penuh

#### Scenario: Sync saat video diputar

- **WHEN** sinkronisasi selesai saat video aktif diputar dan item aktif masih ada
- **THEN** video tetap diputar sampai selesai lalu lanjut tanpa stall

#### Scenario: Sync mengganti daftar

- **WHEN** sinkronisasi mengganti daftar dan item aktif tidak lagi ada
- **THEN** kiosk pindah ke slide pertama daftar baru dan menjadwalkan ulang timer

#### Scenario: Sync gagal saat video diputar

- **WHEN** sinkronisasi gagal saat video diputar
- **THEN** daftar lama tetap dipakai dan jadwal video tidak berubah
