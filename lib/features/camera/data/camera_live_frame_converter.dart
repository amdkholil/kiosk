import 'dart:typed_data';

import '../domain/camera_frame.dart';
import '../../face/domain/gray_image.dart';

/// Konversi frame RGBA mentah ke grayscale/RGB untuk model wajah.
class CameraLiveFrameConverter {
  const CameraLiveFrameConverter();

  GrayImage toGray(CameraLiveFrame frame) {
    final rgba = frame.rgbaBytes;
    final count = frame.width * frame.height;
    if (rgba.length < count * 4) {
      throw ArgumentError('Frame RGBA tidak lengkap');
    }
    final pixels = Uint8List(count);
    for (var index = 0; index < count; index++) {
      final offset = index * 4;
      final red = rgba[offset];
      final green = rgba[offset + 1];
      final blue = rgba[offset + 2];
      pixels[index] = (0.299 * red + 0.587 * green + 0.114 * blue)
          .round()
          .clamp(0, 255);
    }
    return GrayImage(width: frame.width, height: frame.height, pixels: pixels);
  }

  Uint8List toRgb(CameraLiveFrame frame) {
    final rgba = frame.rgbaBytes;
    final count = frame.width * frame.height;
    if (rgba.length < count * 4) {
      throw ArgumentError('Frame RGBA tidak lengkap');
    }
    final rgb = Uint8List(count * 3);
    for (var index = 0; index < count; index++) {
      final source = index * 4;
      final target = index * 3;
      rgb[target] = rgba[source];
      rgb[target + 1] = rgba[source + 1];
      rgb[target + 2] = rgba[source + 2];
    }
    return rgb;
  }
}
