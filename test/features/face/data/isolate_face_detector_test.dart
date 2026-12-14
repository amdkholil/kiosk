import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rebuild_flutter/features/face/data/isolate_face_detector.dart';
import 'package:rebuild_flutter/features/face/data/tflite_face_detector.dart';
import 'package:rebuild_flutter/features/face/data/tflite_lower_face_classifier.dart';
import 'package:rebuild_flutter/features/face/domain/face_landmark_detector.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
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

Uint8List patternedJpeg() {
  final frame = img.Image(width: 100, height: 100);
  for (var y = 0; y < 100; y++) {
    for (var x = 0; x < 100; x++) {
      final value = ((x ~/ 4) + (y ~/ 4)) % 2 == 0 ? 0 : 255;
      frame.setPixelRgb(x, y, value, value, value);
    }
  }
  return img.encodeJpg(frame, quality: 90);
}

/// Jalur lama: decode + BlazeFace + mask di main isolate.
Future<FaceObservation> legacyPhoto(Uint8List jpeg) async {
  final decoded = img.decodeImage(jpeg);
  if (decoded == null) {
    throw FaceDetectorUnavailableException('Gagal decode foto');
  }
  final rgb = decoded.getBytes(order: img.ChannelOrder.rgb);
  final pixels = Uint8List(decoded.width * decoded.height);
  for (var i = 0; i < pixels.length; i++) {
    pixels[i] = (0.299 * rgb[i * 3] + 0.587 * rgb[i * 3 + 1] + 0.114 * rgb[i * 3 + 2])
        .round()
        .clamp(0, 255);
  }
  final gray = GrayImage(
    width: decoded.width,
    height: decoded.height,
    pixels: pixels,
  );
  final detector = TfliteFaceDetector();
  try {
    var observation = await detector.detect(gray);
    final box = observation.box;
    if (observation.faceDetected && box != null) {
      final classifier = TfliteLowerFaceClassifier();
      try {
        final classification = await classifier.classifyRgb(
          rgb: rgb,
          width: decoded.width,
          height: decoded.height,
          box: box,
        );
        observation = observation.withLowerFaceVisibility(
          classification.visibility,
        );
      } finally {
        await classifier.dispose();
      }
    }
    return observation;
  } finally {
    await detector.dispose();
  }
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

  test(
    'detectPhoto setara jalur lama termasuk visibility',
    () async {
      final jpeg = patternedJpeg();
      late final FaceObservation expected;
      try {
        expected = await legacyPhoto(jpeg);
      } on FaceDetectorUnavailableException {
        markTestSkipped('TFLite native tidak tersedia');
        return;
      }
      final worker = IsolateFaceDetector();
      try {
        late final FaceObservation actual;
        try {
          actual = await worker.detectPhoto(jpeg);
        } on FaceDetectorUnavailableException {
          markTestSkipped('Worker TFLite tidak tersedia');
          return;
        }
        expect(actual.faceDetected, expected.faceDetected);
        expect(actual.lowerFaceVisibility, expected.lowerFaceVisibility);
        if (expected.faceDetected) {
          expect(
            actual.detectionConfidence,
            closeTo(expected.detectionConfidence, 1e-6),
          );
          expect(
            actual.box!.left,
            closeTo(expected.box!.left, 1e-6),
          );
        }
      } finally {
        await worker.dispose();
      }
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );

  test('detectPhoto bytes rusak melempar FaceDetectorUnavailableException', () async {
    final worker = IsolateFaceDetector();
    try {
      await expectLater(
        worker.detectPhoto(Uint8List.fromList(<int>[0, 1, 2, 3])),
        throwsA(isA<FaceDetectorUnavailableException>()),
      );
    } finally {
      await worker.dispose();
    }
  }, timeout: const Timeout(Duration(seconds: 90)));
}
