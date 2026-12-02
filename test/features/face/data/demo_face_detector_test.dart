import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';
import 'package:rebuild_flutter/features/face/data/demo_face_detector.dart';

void main() {
  test('demo detector selalu menghasilkan wajah valid', () async {
    const detector = DemoFaceDetector();
    final observation = await detector.detect(
      GrayImage.filled(width: 10, height: 10, value: 128),
    );

    expect(observation.faceDetected, isTrue);
    expect(observation.detectionConfidence, greaterThan(0.9));
    expect(observation.leftEye, isNotNull);
    expect(observation.rightEye, isNotNull);
    expect(observation.lowerFaceVisibility, 1.0);
  });
}
