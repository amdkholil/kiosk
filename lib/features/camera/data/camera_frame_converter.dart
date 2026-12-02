import 'dart:typed_data';

import 'package:camera/camera.dart';

import '../../face/domain/gray_image.dart';

class CameraFrameConverter {
  const CameraFrameConverter();

  GrayImage convert(CameraImage image) {
    final group = image.format.group;
    final plane = image.planes.first;
    switch (group) {
      case ImageFormatGroup.bgra8888:
        return grayFromBgra(
          bytes: plane.bytes,
          width: image.width,
          height: image.height,
          bytesPerRow: plane.bytesPerRow,
          bytesPerPixel: plane.bytesPerPixel ?? 4,
        );
      case ImageFormatGroup.yuv420:
      case ImageFormatGroup.nv21:
        return grayFromYPlane(
          bytes: plane.bytes,
          width: image.width,
          height: image.height,
          bytesPerRow: plane.bytesPerRow,
        );
      default:
        throw UnsupportedError(
          'Format kamera ${group.name} tidak didukung',
        );
    }
  }

  static GrayImage grayFromBgra({
    required Uint8List bytes,
    required int width,
    required int height,
    required int bytesPerRow,
    int bytesPerPixel = 4,
  }) {
    final pixels = Uint8List(width * height);
    for (var y = 0; y < height; y++) {
      final rowStart = y * bytesPerRow;
      for (var x = 0; x < width; x++) {
        final offset = rowStart + x * bytesPerPixel;
        if (offset + 2 >= bytes.length) {
          continue;
        }
        final blue = bytes[offset];
        final green = bytes[offset + 1];
        final red = bytes[offset + 2];
        final value = (0.299 * red + 0.587 * green + 0.114 * blue).round();
        pixels[y * width + x] = value < 0
            ? 0
            : value > 255
                ? 255
                : value;
      }
    }
    return GrayImage(width: width, height: height, pixels: pixels);
  }

  static GrayImage grayFromYPlane({
    required Uint8List bytes,
    required int width,
    required int height,
    required int bytesPerRow,
  }) {
    final pixels = Uint8List(width * height);
    for (var y = 0; y < height; y++) {
      final rowStart = y * bytesPerRow;
      for (var x = 0; x < width; x++) {
        final offset = rowStart + x;
        pixels[y * width + x] = offset < bytes.length ? bytes[offset] : 0;
      }
    }
    return GrayImage(width: width, height: height, pixels: pixels);
  }
}
