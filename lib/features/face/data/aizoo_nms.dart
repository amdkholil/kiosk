import 'dart:typed_data';

/// Single-class NMS untuk output AIZOO.
class AizooNms {
  const AizooNms._();

  static List<int> suppress({
    required Float32List boxes,
    required List<double> scores,
    double confidenceThreshold = 0.5,
    double iouThreshold = 0.4,
    int keepTopK = -1,
  }) {
    if (boxes.length != scores.length * 4) {
      throw ArgumentError('Jumlah box dan skor tidak cocok');
    }

    final candidates = <int>[
      for (var index = 0; index < scores.length; index++)
        if (scores[index] >= confidenceThreshold) index,
    ]..sort((left, right) => scores[right].compareTo(scores[left]));

    final kept = <int>[];
    final suppressed = List<bool>.filled(candidates.length, false);
    for (var i = 0; i < candidates.length; i++) {
      if (suppressed[i]) {
        continue;
      }
      final current = candidates[i];
      kept.add(current);
      if (keepTopK > 0 && kept.length >= keepTopK) {
        break;
      }

      final currentOffset = current * 4;
      final currentArea = _area(boxes, currentOffset);
      for (var j = i + 1; j < candidates.length; j++) {
        if (suppressed[j]) {
          continue;
        }
        final otherOffset = candidates[j] * 4;
        final overlap = _intersection(boxes, currentOffset, otherOffset);
        if (overlap <= 0) {
          continue;
        }
        final union = currentArea + _area(boxes, otherOffset) - overlap;
        if (union > 0 && overlap / union > iouThreshold) {
          suppressed[j] = true;
        }
      }
    }
    return kept;
  }

  static double _area(Float32List boxes, int offset) {
    final width = boxes[offset + 2] - boxes[offset] + 1e-3;
    final height = boxes[offset + 3] - boxes[offset + 1] + 1e-3;
    return width * height;
  }

  static double _intersection(Float32List boxes, int left, int right) {
    final xMin = boxes[left] > boxes[right] ? boxes[left] : boxes[right];
    final yMin = boxes[left + 1] > boxes[right + 1]
        ? boxes[left + 1]
        : boxes[right + 1];
    final xMax = boxes[left + 2] < boxes[right + 2]
        ? boxes[left + 2]
        : boxes[right + 2];
    final yMax = boxes[left + 3] < boxes[right + 3]
        ? boxes[left + 3]
        : boxes[right + 3];
    final width = xMax - xMin;
    final height = yMax - yMin;
    if (width <= 0 || height <= 0) {
      return 0;
    }
    return width * height;
  }
}
