class NormalizedPoint {
  const NormalizedPoint(this.x, this.y);

  final double x;
  final double y;

  bool get isNormalized => x >= 0 && x <= 1 && y >= 0 && y <= 1;
}

class NormalizedBox {
  const NormalizedBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
  double get area => width * height;

  double intersectionOverUnion(NormalizedBox other) {
    final interLeft = left > other.left ? left : other.left;
    final interTop = top > other.top ? top : other.top;
    final interRight = right < other.right ? right : other.right;
    final interBottom = bottom < other.bottom ? bottom : other.bottom;
    final interWidth = (interRight - interLeft).clamp(0.0, 1.0);
    final interHeight = (interBottom - interTop).clamp(0.0, 1.0);
    final intersection = interWidth * interHeight;
    final union = area + other.area - intersection;
    return union <= 0 ? 0 : intersection / union;
  }
}

class FaceObservation {
  const FaceObservation({
    required this.faceDetected,
    this.detectionConfidence = 0,
    this.faceSizeRatio = 0,
    this.box,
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
  final NormalizedBox? box;
  final NormalizedPoint? leftEye;
  final NormalizedPoint? rightEye;
  final NormalizedPoint? nose;
  final NormalizedPoint? mouth;
  final double? leftEyeContrast;
  final double? rightEyeContrast;
  final double? lowerFaceVisibility;

  FaceObservation copyWith({
    bool? faceDetected,
    double? detectionConfidence,
    double? faceSizeRatio,
    NormalizedBox? box,
    NormalizedPoint? leftEye,
    NormalizedPoint? rightEye,
    NormalizedPoint? nose,
    NormalizedPoint? mouth,
    double? leftEyeContrast,
    double? rightEyeContrast,
    double? lowerFaceVisibility,
  }) {
    return FaceObservation(
      faceDetected: faceDetected ?? this.faceDetected,
      detectionConfidence: detectionConfidence ?? this.detectionConfidence,
      faceSizeRatio: faceSizeRatio ?? this.faceSizeRatio,
      box: box ?? this.box,
      leftEye: leftEye ?? this.leftEye,
      rightEye: rightEye ?? this.rightEye,
      nose: nose ?? this.nose,
      mouth: mouth ?? this.mouth,
      leftEyeContrast: leftEyeContrast ?? this.leftEyeContrast,
      rightEyeContrast: rightEyeContrast ?? this.rightEyeContrast,
      lowerFaceVisibility: lowerFaceVisibility ?? this.lowerFaceVisibility,
    );
  }

  FaceObservation withLowerFaceVisibility(double? value) {
    return FaceObservation(
      faceDetected: faceDetected,
      detectionConfidence: detectionConfidence,
      faceSizeRatio: faceSizeRatio,
      box: box,
      leftEye: leftEye,
      rightEye: rightEye,
      nose: nose,
      mouth: mouth,
      leftEyeContrast: leftEyeContrast,
      rightEyeContrast: rightEyeContrast,
      lowerFaceVisibility: value,
    );
  }
}
