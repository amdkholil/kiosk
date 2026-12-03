import 'face_observation.dart';
import 'lower_face_classifier.dart';

/// Hasil satu deteksi wajah + status masker dari model AIZOO.
class FaceMaskDetection {
  const FaceMaskDetection({
    required this.box,
    required this.confidence,
    required this.label,
  });

  final NormalizedBox box;
  final double confidence;
  final MaskLabel? label;

  double? get lowerFaceVisibility => visibilityForMaskLabel(label);
}
