import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/domain/blaze_face_post_processor.dart';
import 'package:rebuild_flutter/features/face/domain/face_landmark_detector.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';
import 'package:rebuild_flutter/features/face/data/face_detector_runner.dart';
import 'package:rebuild_flutter/features/face/data/tflite_face_detector.dart';

class FakeRunner implements FaceDetectorRunner {
  FakeRunner({required this.output, this.inputSize = 128, this.loadError});

  final FaceDetectorRawOutput output;
  @override
  final int inputSize;
  final Object? loadError;
  Float32List? lastInput;

  @override
  Future<void> load() async {
    final error = loadError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<FaceDetectorRawOutput> run(Float32List input) async {
    lastInput = input;
    return output;
  }

  @override
  Future<void> dispose() async {}
}

GrayImage patternedImage() {
  final pixels = Uint8List(100 * 100);
  for (var y = 0; y < 100; y++) {
    for (var x = 0; x < 100; x++) {
      pixels[y * 100 + x] = ((x ~/ 4) + (y ~/ 4)) % 2 == 0 ? 0 : 255;
    }
  }
  return GrayImage(width: 100, height: 100, pixels: pixels);
}

int centerAnchorIndex() {
  final anchors = BlazeFaceAnchors.generate(inputSize: 128);
  var bestIndex = 0;
  var bestDistance = double.infinity;
  for (var index = 0; index < anchors.length; index++) {
    final anchor = anchors[index];
    final distance =
        (anchor.xCenter - 0.5).abs() + (anchor.yCenter - 0.5).abs();
    if (distance < bestDistance) {
      bestDistance = distance;
      bestIndex = index;
    }
  }
  return bestIndex;
}

FaceDetectorRawOutput outputWithFace() {
  final index = centerAnchorIndex();
  final regressors = List<double>.filled(896 * 16, 0);
  final offset = index * 16;
  regressors[offset + 2] = 32;
  regressors[offset + 3] = 32;
  final classificators = List<double>.filled(896, -10);
  classificators[index] = 10;
  return FaceDetectorRawOutput(
    regressors: regressors,
    classificators: classificators,
  );
}

FaceDetectorRawOutput outputWithoutFace() {
  return FaceDetectorRawOutput(
    regressors: List<double>.filled(896 * 16, 0),
    classificators: List<double>.filled(896, -10),
  );
}

void main() {
  test('mendeteksi wajah dan mengisi landmark serta kontras mata', () async {
    final runner = FakeRunner(output: outputWithFace());
    final detector = TfliteFaceDetector(runner: runner);

    final observation = await detector.detect(patternedImage());

    expect(observation.faceDetected, isTrue);
    expect(observation.detectionConfidence, greaterThan(0.99));
    expect(observation.leftEye, isNotNull);
    expect(observation.rightEye, isNotNull);
    expect(observation.nose, isNotNull);
    expect(observation.mouth, isNotNull);
    expect(observation.leftEyeContrast, greaterThan(0.15));
    expect(observation.rightEyeContrast, greaterThan(0.15));
    expect(observation.lowerFaceVisibility, isNull);
    expect(runner.lastInput, hasLength(128 * 128 * 3));
  });

  test('letterbox frame non-persegi dan memetakan box ke frame asli', () async {
    final runner = FakeRunner(output: outputWithFace());
    final detector = TfliteFaceDetector(runner: runner);
    final image = GrayImage.filled(width: 200, height: 100, value: 128);

    final observation = await detector.detect(image);

    expect(runner.lastInput, isNotNull);
    expect(runner.lastInput!.first, closeTo(-1.0, 1e-6));
    final centerOffset = ((32 * 128) + 64) * 3;
    expect(runner.lastInput![centerOffset], isNot(closeTo(-1.0, 1e-6)));
    expect(observation.box!.width, closeTo(0.25, 0.02));
    expect(observation.box!.height, closeTo(0.5, 0.02));
  });

  test('mengembalikan faceDetected false tanpa deteksi', () async {
    final runner = FakeRunner(output: outputWithoutFace());
    final detector = TfliteFaceDetector(runner: runner);

    final observation = await detector.detect(patternedImage());

    expect(observation.faceDetected, isFalse);
  });

  test(
    'kegagalan memuat model menjadi FaceDetectorUnavailableException',
    () async {
      final runner = FakeRunner(
        output: outputWithoutFace(),
        loadError: StateError('native library tidak ditemukan'),
      );
      final detector = TfliteFaceDetector(runner: runner);

      await expectLater(
        detector.detect(patternedImage()),
        throwsA(isA<FaceDetectorUnavailableException>()),
      );
    },
  );
}
