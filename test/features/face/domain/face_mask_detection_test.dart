import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/domain/face_mask_detection.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/lower_face_classifier.dart';

void main() {
  const box = NormalizedBox(left: 0.1, top: 0.2, right: 0.6, bottom: 0.7);

  test('Mask memetakan lower face ke warning 0.3', () {
    const detection = FaceMaskDetection(
      box: box,
      confidence: 0.9,
      label: MaskLabel.maskOn,
    );
    expect(detection.lowerFaceVisibility, 0.3);
  });

  test('NoMask memetakan lower face ke 1.0', () {
    const detection = FaceMaskDetection(
      box: box,
      confidence: 0.9,
      label: MaskLabel.noMask,
    );
    expect(detection.lowerFaceVisibility, 1.0);
  });

  test('label tidak diketahui tidak punya visibility', () {
    const detection = FaceMaskDetection(box: box, confidence: 0.2, label: null);
    expect(detection.lowerFaceVisibility, isNull);
  });
}
