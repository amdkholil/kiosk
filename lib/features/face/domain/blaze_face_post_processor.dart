import 'dart:math' as math;

import 'face_observation.dart';

class BlazeFaceAnchor {
  const BlazeFaceAnchor({
    required this.xCenter,
    required this.yCenter,
    required this.width,
    required this.height,
  });

  final double xCenter;
  final double yCenter;
  final double width;
  final double height;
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
    final interLeft = math.max(left, other.left);
    final interTop = math.max(top, other.top);
    final interRight = math.min(right, other.right);
    final interBottom = math.min(bottom, other.bottom);
    final interWidth = math.max(0.0, interRight - interLeft);
    final interHeight = math.max(0.0, interBottom - interTop);
    final intersection = interWidth * interHeight;
    final union = area + other.area - intersection;
    return union <= 0 ? 0 : intersection / union;
  }
}

class DetectedFace {
  const DetectedFace({
    required this.score,
    required this.box,
    required this.keypoints,
  });

  final double score;
  final NormalizedBox box;
  final List<NormalizedPoint> keypoints;
}

class BlazeFaceAnchors {
  const BlazeFaceAnchors._();

  static List<BlazeFaceAnchor> generate({int inputSize = 128}) {
    const strides = <int>[8, 16, 16, 16];
    const anchorsPerCell = <int>[2, 2, 2, 2];
    final anchors = <BlazeFaceAnchor>[];
    for (var layer = 0; layer < strides.length; layer++) {
      final featureSize = (inputSize / strides[layer]).ceil();
      for (var y = 0; y < featureSize; y++) {
        for (var x = 0; x < featureSize; x++) {
          final xCenter = (x + 0.5) / featureSize;
          final yCenter = (y + 0.5) / featureSize;
          for (var anchor = 0; anchor < anchorsPerCell[layer]; anchor++) {
            anchors.add(
              BlazeFaceAnchor(
                xCenter: xCenter,
                yCenter: yCenter,
                width: 1,
                height: 1,
              ),
            );
          }
        }
      }
    }
    return anchors;
  }
}

class BlazeFacePostProcessor {
  const BlazeFacePostProcessor({
    this.scoreThreshold = 0.5,
    this.iouThreshold = 0.3,
  });

  final double scoreThreshold;
  final double iouThreshold;

  List<DetectedFace> decode({
    required List<double> regressors,
    required List<double> classificators,
    required int inputSize,
    List<BlazeFaceAnchor>? anchors,
  }) {
    final anchorList =
        anchors ?? BlazeFaceAnchors.generate(inputSize: inputSize);
    if (regressors.length < anchorList.length * 16) {
      throw ArgumentError('Panjang regressors tidak sesuai');
    }
    if (classificators.length < anchorList.length) {
      throw ArgumentError('Panjang classificators tidak sesuai');
    }

    final candidates = <DetectedFace>[];
    for (var index = 0; index < anchorList.length; index++) {
      final score = _sigmoid(classificators[index]);
      if (score < scoreThreshold) {
        continue;
      }
      final anchor = anchorList[index];
      final offset = index * 16;
      final xCenter = regressors[offset] / inputSize * anchor.width +
          anchor.xCenter;
      final yCenter = regressors[offset + 1] / inputSize * anchor.height +
          anchor.yCenter;
      final width = regressors[offset + 2] / inputSize * anchor.width;
      final height = regressors[offset + 3] / inputSize * anchor.height;
      if (width <= 0 || height <= 0) {
        continue;
      }
      final keypoints = <NormalizedPoint>[
        for (var keypoint = 0; keypoint < 6; keypoint++)
          NormalizedPoint(
            (regressors[offset + 4 + keypoint * 2] /
                        inputSize *
                        anchor.width +
                    anchor.xCenter)
                .clamp(0.0, 1.0),
            (regressors[offset + 5 + keypoint * 2] /
                        inputSize *
                        anchor.height +
                    anchor.yCenter)
                .clamp(0.0, 1.0),
          ),
      ];
      candidates.add(
        DetectedFace(
          score: score,
          box: NormalizedBox(
            left: (xCenter - width / 2).clamp(0.0, 1.0),
            top: (yCenter - height / 2).clamp(0.0, 1.0),
            right: (xCenter + width / 2).clamp(0.0, 1.0),
            bottom: (yCenter + height / 2).clamp(0.0, 1.0),
          ),
          keypoints: keypoints,
        ),
      );
    }

    candidates.sort((left, right) => right.score.compareTo(left.score));
    final kept = <DetectedFace>[];
    for (final candidate in candidates) {
      final overlaps = kept.any(
        (existing) =>
            candidate.box.intersectionOverUnion(existing.box) > iouThreshold,
      );
      if (!overlaps) {
        kept.add(candidate);
      }
    }
    return kept;
  }

  static double _sigmoid(double value) {
    return 1 / (1 + math.exp(-value));
  }
}
