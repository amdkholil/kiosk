class NormalizedPoint {
  const NormalizedPoint(this.x, this.y);

  final double x;
  final double y;

  bool get isNormalized => x >= 0 && x <= 1 && y >= 0 && y <= 1;
}

class FaceObservation {
  const FaceObservation({
    required this.faceDetected,
    this.detectionConfidence = 0,
    this.faceSizeRatio = 0,
    this.leftEye,
    this.rightEye,
    this.nose,
    this.mouth,
    this.leftEyeContrast,
    this.rightEyeContrast,
    this.lowerFaceVisibility,
  });

  final bool faceDetected;
  final double detectionConfidence;
  final double faceSizeRatio;
  final NormalizedPoint? leftEye;
  final NormalizedPoint? rightEye;
  final NormalizedPoint? nose;
  final NormalizedPoint? mouth;
  final double? leftEyeContrast;
  final double? rightEyeContrast;
  final double? lowerFaceVisibility;
}
