# Spec Delta

## MODIFIED Requirements

### Requirement: Toleransi atribut dan penutup wajah

Gate MUST NOT menolak pengunjung berdasarkan hijab, peci, topi, atau kacamata; gate SHALL menilai visibilitas wajah dan mata, serta SHALL memberi peringatan yang dapat di-override bila masker atau cadar menutup hidung atau mulut melalui kriteria lower face.

#### Scenario: Hijab, peci, atau topi dengan wajah terlihat

- **WHEN** pengunjung memakai hijab, peci, atau topi dan wajah serta mata tetap terlihat
- **THEN** gate dapat memutuskan lulus tanpa memeriksa atribut tersebut

#### Scenario: Kacamata dengan mata terlihat

- **WHEN** pengunjung memakai kacamata dan kontras kedua mata memenuhi ambang
- **THEN** gate tidak menolak hanya karena kacamata

#### Scenario: Masker menutup hidung dan mulut

- **WHEN** model lower face tersedia dan menyatakan hidung atau mulut tertutup karena masker
- **THEN** gate memberi peringatan, bukan kegagalan yang memblokir, sehingga pengunjung dapat mencoba lagi atau petugas dapat memilih override

#### Scenario: Wajah atau mata gagal

- **WHEN** wajah tidak terdeteksi atau mata tidak terlihat
- **THEN** gate tetap memutuskan gagal dan override tidak tersedia
