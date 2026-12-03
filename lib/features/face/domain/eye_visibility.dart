import 'dart:math' as math;

import 'face_observation.dart';
import 'gray_image.dart';

class EyeVisibilityMetrics {
  const EyeVisibilityMetrics({
    required this.leftContrast,
    required this.rightContrast,
    required this.leftVisible,
    required this.rightVisible,
  });

  final double leftContrast;
  final double rightContrast;
  final bool leftVisible;
  final bool rightVisible;
}

class EyeVisibilityHeuristic {
  const EyeVisibilityHeuristic({this.patchRadiusRatio = 0.06});

  final double patchRadiusRatio;

  double contrast(GrayImage image, NormalizedPoint center) {
    if (!center.isNormalized) {
      return 0;
    }
    final centerX = (center.x * image.width).round().clamp(0, image.width - 1);
    final centerY = (center.y * image.height).round().clamp(
      0,
      image.height - 1,
    );
    final radiusX = (patchRadiusRatio * image.width).round().clamp(
      1,
      image.width,
    );
    final radiusY = (patchRadiusRatio * image.height).round().clamp(
      1,
      image.height,
    );
    final startX = (centerX - radiusX).clamp(0, image.width - 1);
    final endX = (centerX + radiusX).clamp(0, image.width - 1);
    final startY = (centerY - radiusY).clamp(0, image.height - 1);
    final endY = (centerY + radiusY).clamp(0, image.height - 1);

    var sum = 0.0;
    var sumSquares = 0.0;
    var count = 0;
    for (var y = startY; y <= endY; y++) {
      for (var x = startX; x <= endX; x++) {
        final value = image.pixelAt(x, y).toDouble();
        sum += value;
        sumSquares += value * value;
        count++;
      }
    }
    if (count == 0) {
      return 0;
    }
    final mean = sum / count;
    if (mean < 8) {
      return 0;
    }
    final variance = math.max(0.0, (sumSquares / count) - (mean * mean));
    final standardDeviation = math.sqrt(variance);
    return (standardDeviation / 64.0).clamp(0.0, 1.0);
  }

  EyeVisibilityMetrics evaluate(
    FaceObservation observation,
    GrayImage image, {
    required double minContrast,
  }) {
    final leftContrast = observation.leftEye == null
        ? 0.0
        : contrast(image, observation.leftEye!);
    final rightContrast = observation.rightEye == null
        ? 0.0
        : contrast(image, observation.rightEye!);
    return EyeVisibilityMetrics(
      leftContrast: leftContrast,
      rightContrast: rightContrast,
      leftVisible: leftContrast >= minContrast,
      rightVisible: rightContrast >= minContrast,
    );
  }
}
