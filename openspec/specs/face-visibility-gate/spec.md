# face-visibility-gate Specification

## Purpose

Memastikan foto check-in menampilkan wajah, mata, dan area hidung atau mulut yang cukup jelas sebelum dikirim ke CRM, dengan keputusan lulus, peringatan, atau gagal.

## Requirements

### Requirement: Tiga kriteria visibilitas

Gate SHALL mengevaluasi wajah terdeteksi, kedua mata terlihat, dan area hidung atau mulut terlihat; setiap kriteria menghasilkan status lulus, peringatan, atau gagal beserta skor dan umpan balik.

#### Scenario: Semua kriteria lulus

- **WHEN** wajah, mata, dan lower face semuanya memenuhi ambang
- **THEN** gate memutuskan lulus

#### Scenario: Satu kriteria meragukan

- **WHEN** tidak ada kriteria gagal tetapi sedikitnya satu kriteria berada di bawah ambang utama
- **THEN** gate memutuskan peringatan

#### Scenario: Satu kriteria gagal

- **WHEN** sedikitnya satu kriteria berada di bawah batas gagal
- **THEN** gate memutuskan gagal

### Requirement: Ambang kriteria wajah

Kriteria wajah SHALL gagal bila wajah tidak terdeteksi atau keyakinan atau ukuran wajah berada di bawah ambang utama dikali `uncertain_band`; SHALL memberi peringatan bila berada di bawah ambang utama tetapi belum mencapai batas gagal; selain itu lulus.

#### Scenario: Wajah tidak terdeteksi

- **WHEN** detektor tidak menemukan wajah
- **THEN** kriteria wajah gagal

#### Scenario: Wajah terlalu kecil atau samar

- **WHEN** keyakinan atau ukuran wajah berada di antara batas gagal dan ambang utama
- **THEN** kriteria wajah memberi peringatan

#### Scenario: Wajah jelas

- **WHEN** keyakinan dan ukuran wajah memenuhi ambang utama
- **THEN** kriteria wajah lulus

### Requirement: Ambang kriteria mata

Kriteria mata SHALL gagal bila landmark salah satu mata tidak tersedia atau kontras salah satu mata berada di bawah ambang utama dikali `uncertain_band`; SHALL memberi peringatan bila kontras berada di bawah ambang utama tetapi belum mencapai batas gagal; selain itu lulus.

#### Scenario: Landmark mata tidak lengkap

- **WHEN** salah satu landmark mata tidak tersedia
- **THEN** kriteria mata gagal

#### Scenario: Kontras mata rendah

- **WHEN** kontras salah satu mata berada di antara batas gagal dan ambang utama
- **THEN** kriteria mata memberi peringatan

#### Scenario: Kedua mata terlihat

- **WHEN** kedua landmark tersedia dan kontras kedua mata memenuhi ambang utama
- **THEN** kriteria mata lulus

### Requirement: Ambang kriteria lower face

Kriteria lower face SHALL memberi peringatan dengan pesan `Mask check is not available. Officer may continue.` bila visibilitas tidak tersedia; SHALL gagal bila visibilitas berada di bawah ambang utama dikali `uncertain_band`; SHALL memberi peringatan bila berada di bawah ambang utama; selain itu lulus.

#### Scenario: Model lower face tidak tersedia

- **WHEN** visibilitas hidung dan mulut tidak tersedia
- **THEN** gate memberi peringatan dan petugas tetap dapat melanjutkan

#### Scenario: Hidung atau mulut tertutup

- **WHEN** visibilitas lower face berada di bawah batas gagal
- **THEN** kriteria lower face gagal

#### Scenario: Hidung dan mulut terlihat

- **WHEN** visibilitas lower face memenuhi ambang utama
- **THEN** kriteria lower face lulus

### Requirement: Prioritas keputusan dan umpan balik

Keputusan satu frame SHALL gagal jika ada kriteria gagal, SHALL peringatan jika tidak ada gagal tetapi ada peringatan, dan SHALL lulus jika semua kriteria lulus; umpan balik SHALL hanya memuat pesan dari kriteria yang tidak lulus.

#### Scenario: Kegagalan mengalahkan peringatan

- **WHEN** satu kriteria gagal dan kriteria lain memberi peringatan
- **THEN** keputusan akhir gagal dan umpan balik hanya memuat pesan kriteria yang tidak lulus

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

### Requirement: Agregasi multi-frame

Gate SHALL mengumpulkan sampel dalam `validation_window_ms`, membuang sampel yang lebih tua dari jendela tersebut, dan SHALL menentukan lulus bila rasio frame lulus minimal `pass_ratio`, gagal bila rasio frame gagal minimal `0.6`, serta peringatan untuk kombinasi lain.

#### Scenario: Mayoritas frame lulus

- **WHEN** rasio frame lulus mencapai `pass_ratio`
- **THEN** keputusan agregat lulus

#### Scenario: Mayoritas frame gagal

- **WHEN** rasio frame gagal mencapai `0.6`
- **THEN** keputusan agregat gagal

#### Scenario: Hasil campuran

- **WHEN** tidak ada rasio lulus atau gagal yang mencapai batas
- **THEN** keputusan agregat peringatan

#### Scenario: Sampel di luar jendela

- **WHEN** sampel baru ditambahkan setelah `validation_window_ms` berlalu
- **THEN** sampel lama tidak lagi dipakai dalam keputusan

### Requirement: Keputusan saat frame belum cukup

Jika jumlah sampel belum mencapai `min_validation_frames`, kiosk SHALL memakai keputusan frame tunggal yang baru dievaluasi agar alur capture-once tetap dapat memutuskan.

#### Scenario: Capture-once hanya menghasilkan satu frame

- **WHEN** hanya satu frame tersedia dan `min_validation_frames` lebih besar dari satu
- **THEN** kiosk memakai keputusan frame tunggal tersebut untuk melanjutkan atau menghentikan check-in

### Requirement: Pemilihan frame terbaik

Gate SHALL memilih frame terbaik berdasarkan skor kriteria ditambah bobot ketajaman maksimal `0.1`, dan SHALL memakai kriteria frame terbaik pada keputusan agregat.

#### Scenario: Frame dengan skor tertinggi dipilih

- **WHEN** beberapa frame berada dalam jendela validasi
- **THEN** kriteria dan skor frame dengan nilai tertinggi dipakai pada hasil keputusan

### Requirement: Gate gagal memblokir upload

Jika keputusan gate gagal, kiosk MUST NOT mengirim foto ke CRM dan SHALL kembali ke layar Check In agar pengunjung dapat mencoba lagi.

#### Scenario: Foto gagal divalidasi

- **WHEN** gate memutuskan gagal dan tidak ada override
- **THEN** tidak ada `PUT` status ke CRM dan kiosk kembali ke layar Check In

### Requirement: Peringatan memerlukan retry atau override

Jika keputusan gate peringatan, kiosk SHALL menahan pengiriman sampai pengunjung mencoba lagi atau petugas memilih override; override SHALL mengirim foto dan menandai rekaman sebagai `overridden`.

#### Scenario: Peringatan tanpa tindakan

- **WHEN** gate memutuskan peringatan
- **THEN** kiosk menampilkan umpan balik, tombol coba lagi, dan tombol override tanpa mengirim status ke CRM

#### Scenario: Petugas melakukan override

- **WHEN** petugas memilih override pada peringatan
- **THEN** kiosk mengirim foto ke CRM dan mencatat rekaman dengan `overridden=true`

### Requirement: Mode bayangan tidak memblokir

Dalam mode bayangan, kiosk SHALL mencatat keputusan gate dan apakah keputusan tersebut akan memblokir, tetapi SHALL tetap mengirim foto ke CRM tanpa menunggu override.

#### Scenario: Keputusan gagal dalam mode bayangan

- **WHEN** gate memutuskan gagal saat `shadow_mode=true`
- **THEN** kiosk tetap mengirim status check-in dan mencatat `would_block=true`

### Requirement: Privasi rekaman mode bayangan

Rekaman mode bayangan SHALL memuat nomor visit, keputusan, skor, `would_block`, `overridden`, dan umpan balik, serta MUST NOT memuat foto atau kredensial.

#### Scenario: Log mode bayangan ditulis

- **WHEN** mode bayangan mencatat keputusan gate
- **THEN** entri log memuat field keputusan yang diizinkan dan tidak memuat foto atau kredensial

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
