import 'dart:typed_data';

import '../domain/face_observation.dart';

enum MaskLabel { maskOn, maskIncorrect, noMask }

class LowerFaceClassification {
  const LowerFaceClassification({
    required this.label,
    required this.confidence,
  });

  const LowerFaceClassification.unknown({required this.confidence})
    : label = null;

  final MaskLabel? label;
  final double confidence;

  double? get visibility {
    switch (label) {
      case MaskLabel.maskOn:
        return 0.3;
      case MaskLabel.maskIncorrect:
        return 0.3;
      case MaskLabel.noMask:
        return 1.0;
      case null:
        return null;
    }
  }
}

abstract interface class LowerFaceClassifier {
  Future<LowerFaceClassification> classifyRgb({
    required Uint8List rgb,
    required int width,
    required int height,
    required NormalizedBox box,
  });

  Future<void> dispose();
}

double? visibilityForMaskLabel(MaskLabel? label) {
  switch (label) {
    case MaskLabel.maskOn:
      return 0.3;
    case MaskLabel.maskIncorrect:
      return 0.3;
    case MaskLabel.noMask:
      return 1.0;
    case null:
      return null;
  }
}
