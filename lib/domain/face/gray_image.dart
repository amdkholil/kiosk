import 'dart:typed_data';

class GrayImage {
  GrayImage({
    required this.width,
    required this.height,
    required this.pixels,
  }) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Ukuran gambar harus lebih besar dari nol');
    }
    if (pixels.length != width * height) {
      throw ArgumentError(
        'Panjang piksel (${pixels.length}) tidak sesuai $width x $height',
      );
    }
  }

  final int width;
  final int height;
  final Uint8List pixels;

  int pixelAt(int x, int y) => pixels[y * width + x];

  factory GrayImage.filled({
    required int width,
    required int height,
    required int value,
  }) {
    return GrayImage(
      width: width,
      height: height,
      pixels: Uint8List(width * height)..fillRange(0, width * height, value),
    );
  }
}
