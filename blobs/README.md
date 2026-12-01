# TensorFlow Lite Native Library (Windows)

`tflite_flutter` memuat DLL dari:

```
<folder exe>/blobs/libtensorflowlite_c-win.dll
```

`windows/CMakeLists.txt` menyalin DLL ini ke bundle saat build.

## Isi repo

Repo sudah menyertakan:

```
blobs/libtensorflowlite_c-win.dll
```

Berasal dari prebuilt TensorFlow Lite C **v2.17.1** (Windows x64) milik
[`tphakala/tflite_c`](https://github.com/tphakala/tflite_c/releases/tag/v2.17.1),
nama asli `tensorflowlite_c-2.17.1.dll`, lalu di-rename agar sesuai dengan
nama yang dicari `tflite_flutter`.

- SHA-256: `882e6d8f9866ff84f23d4b964c145b7f0f0a8907fa830dcd8c499e7c46bf3365`
- Lisensi: Apache-2.0 (TensorFlow)

## Mengganti DLL

Jika ingin memakai build TensorFlow Lite sendiri:

1. Build library C untuk Windows x64 mengikuti panduan resmi:
   - https://www.tensorflow.org/lite/guide/build_cmake
2. Timpa `blobs/libtensorflowlite_c-win.dll` dengan DLL hasil build.
3. Pastikan arsitekturnya x64 dan nama file tetap sama.

Tanpa DLL, aplikasi tetap bisa di-build, tetapi inferensi TFLite akan gagal dan
capture menampilkan pesan model tidak tersedia.
