import 'dart:math' as math;
import 'dart:typed_data';

/// Anchor dan decoder untuk model AIZOO FaceMaskDetection.
///
/// Konfigurasi mengikuti repo AIZOOTech/FaceMaskDetection:
/// 5 feature map, 3 anchor per lokasi, total 4479 anchor.
class AizooAnchors {
  const AizooAnchors._();

  static const List<int> featureMapSizes = <int>[33, 17, 9, 5, 3];
  static const List<List<double>> anchorSizes = <List<double>>[
    <double>[0.04, 0.056],
    <double>[0.08, 0.11],
    <double>[0.16, 0.22],
    <double>[0.32, 0.45],
    <double>[0.64, 0.72],
  ];
  static const List<double> anchorRatios = <double>[1, 0.62, 0.42];
  static const List<double> variances = <double>[0.1, 0.1, 0.2, 0.2];

  static const int anchorCount = 5972;

  /// Menghasilkan anchor datar `[xmin, ymin, xmax, ymax]`.
  static Float32List generate() {
    final boxes = Float32List(anchorCount * 4);
    var cursor = 0;

    for (var level = 0; level < featureMapSizes.length; level++) {
      final size = featureMapSizes[level];
      final offsets = _offsetsForLevel(level);
      for (var y = 0; y < size; y++) {
        final centerY = (y + 0.5) / size;
        for (var x = 0; x < size; x++) {
          final centerX = (x + 0.5) / size;
          for (var anchor = 0; anchor < offsets.length; anchor += 4) {
            boxes[cursor] = centerX + offsets[anchor];
            boxes[cursor + 1] = centerY + offsets[anchor + 1];
            boxes[cursor + 2] = centerX + offsets[anchor + 2];
            boxes[cursor + 3] = centerY + offsets[anchor + 3];
            cursor += 4;
          }
        }
      }
    }

    return boxes;
  }

  static List<double> _offsetsForLevel(int level) {
    final offsets = <double>[];
    final sizes = anchorSizes[level];
    for (final scale in sizes) {
      offsets.addAll(<double>[-scale / 2, -scale / 2, scale / 2, scale / 2]);
    }
    final base = sizes.first;
    for (final ratio in anchorRatios.skip(1)) {
      final width = base * math.sqrt(ratio);
      final height = base / math.sqrt(ratio);
      offsets.addAll(<double>[-width / 2, -height / 2, width / 2, height / 2]);
    }
    return offsets;
  }

  /// Decode output mentah model menjadi box ternormalisasi `0..1`.
  static Float32List decode(Float32List anchors, List<double> raw) {
    if (raw.length < anchorCount * 4) {
      throw ArgumentError('Output box lebih pendek dari jumlah anchor');
    }
    final boxes = Float32List(anchorCount * 4);
    for (var index = 0; index < anchorCount; index++) {
      final anchorOffset = index * 4;
      final rawOffset = index * 4;
      final ax1 = anchors[anchorOffset];
      final ay1 = anchors[anchorOffset + 1];
      final ax2 = anchors[anchorOffset + 2];
      final ay2 = anchors[anchorOffset + 3];
      final anchorCenterX = (ax1 + ax2) / 2;
      final anchorCenterY = (ay1 + ay2) / 2;
      final anchorWidth = ax2 - ax1;
      final anchorHeight = ay2 - ay1;

      final dx = raw[rawOffset] * variances[0];
      final dy = raw[rawOffset + 1] * variances[1];
      final dw = raw[rawOffset + 2] * variances[2];
      final dh = raw[rawOffset + 3] * variances[3];

      final centerX = dx * anchorWidth + anchorCenterX;
      final centerY = dy * anchorHeight + anchorCenterY;
      final width = math.exp(dw) * anchorWidth;
      final height = math.exp(dh) * anchorHeight;

      boxes[anchorOffset] = (centerX - width / 2).clamp(0.0, 1.0);
      boxes[anchorOffset + 1] = (centerY - height / 2).clamp(0.0, 1.0);
      boxes[anchorOffset + 2] = (centerX + width / 2).clamp(0.0, 1.0);
      boxes[anchorOffset + 3] = (centerY + height / 2).clamp(0.0, 1.0);
    }
    return boxes;
  }
}
