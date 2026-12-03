# TensorFlow Lite Native Library (Windows + Linux)

`tflite_flutter` memuat library native dari folder `blobs/` di samping
executable:

```
<folder exe>/blobs/libtensorflowlite_c-win.dll     # Windows x64
<folder exe>/blobs/libtensorflowlite_c-linux.so    # Linux x86_64
```

`windows/CMakeLists.txt` dan `linux/CMakeLists.txt` menyalin library yang
sesuai ke bundle saat build.

## Isi repo

| Platform | File | Sumber | SHA-256 |
|---|---|---|---|
| Windows x64 | `blobs/libtensorflowlite_c-win.dll` | [`tphakala/tflite_c` v2.17.1](https://github.com/tphakala/tflite_c/releases/tag/v2.17.1), asli `tensorflowlite_c-2.17.1.dll` | `882e6d8f9866ff84f23d4b964c145b7f0f0a8907fa830dcd8c499e7c46bf3365` |
| Linux x86_64 | `blobs/libtensorflowlite_c-linux.so` | [`tphakala/tflite_c` v2.17.1](https://github.com/tphakala/tflite_c/releases/tag/v2.17.1), asli `libtensorflowlite_c.so.2.17.1` | `25465edb5cd7aadd00249d4d28f1d922ce5cc90195ad4403458111dd63493bae` |

Lisensi: Apache-2.0 (TensorFlow).

## Mengganti library

Jika ingin memakai build TensorFlow Lite sendiri:

1. Build library C untuk platform target mengikuti panduan resmi:
   - https://www.tensorflow.org/lite/guide/build_cmake
2. Timpa file di `blobs/` dengan hasil build.
3. Pastikan arsitekturnya sesuai (Windows x64 atau Linux x86_64) dan nama file
   tetap sama seperti tabel di atas.
4. Catat sumber dan checksum baru di README ini.

Tanpa library, aplikasi tetap bisa di-build, tetapi inferensi TFLite akan gagal
dan capture menampilkan pesan model tidak tersedia.
