import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/domain/lower_face_classifier.dart';

void main() {
  group('visibilityForMaskLabel', () {
    test('Mask On memberi peringatan yang dapat di-override', () {
      expect(visibilityForMaskLabel(MaskLabel.maskOn), 0.3);
    });

    test('Mask Incorrect memberi peringatan', () {
      expect(visibilityForMaskLabel(MaskLabel.maskIncorrect), 0.3);
    });

    test('No Mask terlihat', () {
      expect(visibilityForMaskLabel(MaskLabel.noMask), 1.0);
    });

    test('label tidak diketahui menghasilkan null', () {
      expect(visibilityForMaskLabel(null), isNull);
    });
  });

  test('classification unknown tidak punya visibility', () {
    const result = LowerFaceClassification.unknown(confidence: 0.2);
    expect(result.label, isNull);
    expect(result.visibility, isNull);
    expect(result.confidence, 0.2);
  });
}
