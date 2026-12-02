import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/camera/data/camera_frame_converter.dart';

void main() {
  group('CameraFrameConverter.grayFromBgra', () {
    test('mengonversi BGRA ke grayscale', () {
      final image = CameraFrameConverter.grayFromBgra(
        bytes: Uint8List.fromList(<int>[
          0, 0, 255, 255, // merah
          0, 255, 0, 255, // hijau
        ]),
        width: 2,
        height: 1,
        bytesPerRow: 8,
      );

      expect(image.width, 2);
      expect(image.height, 1);
      expect(image.pixels[0], 76); // 0.299 * 255
      expect(image.pixels[1], 150); // 0.587 * 255
    });

    test('menghormati bytesPerRow dengan padding', () {
      final image = CameraFrameConverter.grayFromBgra(
        bytes: Uint8List.fromList(<int>[
          0, 0, 255, 255,
          9, 9, 9, 9,
        ]),
        width: 1,
        height: 1,
        bytesPerRow: 8,
      );

      expect(image.pixels.single, 76);
    });
  });

  group('CameraFrameConverter.grayFromYPlane', () {
    test('mengambil plane Y dan menghormati padding', () {
      final image = CameraFrameConverter.grayFromYPlane(
        bytes: Uint8List.fromList(<int>[
          10, 20, 99,
          30, 40, 99,
        ]),
        width: 2,
        height: 2,
        bytesPerRow: 3,
      );

      expect(image.pixels, <int>[10, 20, 30, 40]);
    });
  });
}
