import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/domain/eye_visibility.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';

GrayImage patternedImage({int width = 100, int height = 100}) {
  final pixels = Uint8List(width * height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      pixels[y * width + x] = ((x ~/ 4) + (y ~/ 4)) % 2 == 0 ? 0 : 255;
    }
  }
  return GrayImage(width: width, height: height, pixels: pixels);
}

void main() {
  group('EyeVisibilityHeuristic', () {
    const heuristic = EyeVisibilityHeuristic();
    const center = NormalizedPoint(0.4, 0.4);

    test('gambar seragam memiliki kontras rendah', () {
      final image = GrayImage.filled(width: 100, height: 100, value: 128);
      expect(heuristic.contrast(image, center), lessThan(0.15));
    });

    test('gambar gelap seragam dianggap tidak terlihat', () {
      final image = GrayImage.filled(width: 100, height: 100, value: 0);
      expect(heuristic.contrast(image, center), 0);
    });

    test('gambar berpola memiliki kontras tinggi', () {
      final image = patternedImage();
      expect(heuristic.contrast(image, center), greaterThan(0.5));
    });

    test('titik di luar area ternormalisasi menghasilkan nol', () {
      final image = patternedImage();
      expect(heuristic.contrast(image, const NormalizedPoint(1.5, 0.5)), 0);
    });

    test('evaluate menandai mata terlihat ketika kontras cukup', () {
      final image = patternedImage();
      const observation = FaceObservation(
        faceDetected: true,
        leftEye: NormalizedPoint(0.35, 0.4),
        rightEye: NormalizedPoint(0.6, 0.4),
      );

      final metrics = heuristic.evaluate(
        observation,
        image,
        minContrast: 0.15,
      );

      expect(metrics.leftVisible, isTrue);
      expect(metrics.rightVisible, isTrue);
      expect(metrics.leftContrast, greaterThan(0.5));
    });

    test('evaluate menandai mata tidak terlihat tanpa landmark', () {
      final image = patternedImage();
      const observation = FaceObservation(faceDetected: true);

      final metrics = heuristic.evaluate(
        observation,
        image,
        minContrast: 0.15,
      );

      expect(metrics.leftVisible, isFalse);
      expect(metrics.rightVisible, isFalse);
      expect(metrics.leftContrast, 0);
    });
  });
}
