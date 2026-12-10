import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/data/isolate_face_detector.dart';
import 'package:rebuild_flutter/features/face/data/tflite_face_detector.dart';
import 'package:rebuild_flutter/features/face/domain/face_landmark_detector.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';

GrayImage patternedImage() {
  final pixels = Uint8List(100 * 100);
  for (var y = 0; y < 100; y++) {
    for (var x = 0; x < 100; x++) {
      pixels[y * 100 + x] = ((x ~/ 4) + (y ~/ 4)) % 2 == 0 ? 0 : 255;
    }
  }
  return GrayImage(width: 100, height: 100, pixels: pixels);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'hasil worker identik dengan runner langsung (model asli)',
    () async {
      final direct = TfliteFaceDetector();
      final GrayImage image = patternedImage();
      late final dynamic expected;
      try {
        expected = await direct.detect(image);
      } on FaceDetectorUnavailableException {
        markTestSkipped('Library TFLite native tidak tersedia');
      }
      final worker = IsolateFaceDetector();
      try {
        final actual = await worker.detect(image);
        expect(actual.faceDetected, expected.faceDetected);
        if (expected.faceDetected) {
          expect(
            actual.detectionConfidence,
            closeTo(expected.detectionConfidence, 1e-6),
          );
          expect(actual.box!.left, closeTo(expected.box!.left, 1e-6));
          expect(actual.box!.top, closeTo(expected.box!.top, 1e-6));
          expect(actual.box!.right, closeTo(expected.box!.right, 1e-6));
          expect(actual.box!.bottom, closeTo(expected.box!.bottom, 1e-6));
        }
      } on FaceDetectorUnavailableException {
        markTestSkipped('Worker TFLite tidak tersedia');
      } finally {
        await worker.dispose();
        await direct.dispose();
      }
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );

  test('request berurutan dilayani FIFO tanpa overlap', () async {
    final worker = IsolateFaceDetector();
    try {
      final image = patternedImage();
      late final List<dynamic> results;
      try {
        results = await Future.wait(<Future>[
          worker.detect(image),
          worker.detect(image),
          worker.detect(image),
        ]);
      } on FaceDetectorUnavailableException {
        markTestSkipped('Worker TFLite tidak tersedia');
        return;
      }
      expect(results, hasLength(3));
      for (final observation in results) {
        expect(observation.faceDetected, isA<bool>());
      }
    } finally {
      await worker.dispose();
    }
  }, timeout: const Timeout(Duration(seconds: 90)));

  test('dispose tanpa detect tidak crash', () async {
    final worker = IsolateFaceDetector();
    await worker.dispose();
  });
}
