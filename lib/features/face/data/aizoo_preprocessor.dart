import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Preprocessing untuk model AIZOO FaceMaskDetection.
class AizooPreprocessor {
  const AizooPreprocessor();

  static const int inputSize = 260;

  /// Mengubah frame RGB menjadi input float32 `260x260x3` dengan nilai `0..1`.
  Float32List preprocess(Uint8List rgb, int width, int height) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Ukuran frame tidak valid');
    }
    final expected = width * height * 3;
    if (rgb.length < expected) {
      throw ArgumentError('Frame RGB tidak lengkap');
    }

    final source = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: rgb.buffer,
      bytesOffset: rgb.offsetInBytes,
      numChannels: 3,
      order: img.ChannelOrder.rgb,
    );
    final resized = img.copyResize(
      source,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );
    final pixels = resized.getBytes(order: img.ChannelOrder.rgb);
    final input = Float32List(inputSize * inputSize * 3);
    for (var index = 0; index < input.length; index++) {
      input[index] = pixels[index] / 255.0;
    }
    return input;
  }
}
