import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/data/aizoo_anchors.dart';
import 'package:rebuild_flutter/features/face/data/aizoo_nms.dart';
import 'package:rebuild_flutter/features/face/data/aizoo_preprocessor.dart';

void main() {
  group('AizooAnchors', () {
    test('menghasilkan jumlah anchor sesuai konfigurasi model', () {
      final anchors = AizooAnchors.generate();
      expect(anchors.length, AizooAnchors.anchorCount * 4);
      expect(AizooAnchors.anchorCount, 5972);
    });

    test('anchor pertama dan terakhir sesuai feature map', () {
      final anchors = AizooAnchors.generate();
      final firstCenter = 0.5 / 33;
      expect(anchors[0], closeTo(firstCenter - 0.02, 1e-6));
      expect(anchors[1], closeTo(firstCenter - 0.02, 1e-6));
      expect(anchors[2], closeTo(firstCenter + 0.02, 1e-6));
      expect(anchors[3], closeTo(firstCenter + 0.02, 1e-6));

      final lastOffset = (AizooAnchors.anchorCount - 1) * 4;
      final lastCenter = 2.5 / 3;
      final width = 0.64 * math.sqrt(0.42);
      final height = 0.64 / math.sqrt(0.42);
      expect(anchors[lastOffset], closeTo(lastCenter - width / 2, 1e-5));
      expect(anchors[lastOffset + 1], closeTo(lastCenter - height / 2, 1e-5));
      expect(anchors[lastOffset + 2], closeTo(lastCenter + width / 2, 1e-5));
      expect(anchors[lastOffset + 3], closeTo(lastCenter + height / 2, 1e-5));
    });

    test('decode tanpa offset mengembalikan anchor', () {
      final anchors = AizooAnchors.generate();
      final decoded = AizooAnchors.decode(
        anchors,
        List<double>.filled(AizooAnchors.anchorCount * 4, 0),
      );
      for (var index = 0; index < 4; index++) {
        expect(decoded[index], closeTo(anchors[index].clamp(0.0, 1.0), 1e-6));
      }
    });

    test('decode meng-clamp koordinat ke 0..1', () {
      final anchors = AizooAnchors.generate();
      final raw = List<double>.filled(AizooAnchors.anchorCount * 4, 0);
      raw[0] = 100;
      raw[1] = 100;
      raw[2] = 100;
      raw[3] = 100;
      final decoded = AizooAnchors.decode(anchors, raw);
      for (var index = 0; index < 4; index++) {
        expect(decoded[index], inInclusiveRange(0.0, 1.0));
      }
    });
  });

  group('AizooNms', () {
    test('menekan box duplikat dan mempertahankan box berbeda', () {
      final boxes = Float32List.fromList(<double>[
        0,
        0,
        0.5,
        0.5,
        0.05,
        0.05,
        0.5,
        0.5,
        0.8,
        0.8,
        1.0,
        1.0,
      ]);
      final scores = <double>[0.9, 0.8, 0.7];
      final kept = AizooNms.suppress(
        boxes: boxes,
        scores: scores,
        confidenceThreshold: 0.5,
        iouThreshold: 0.4,
      );
      expect(kept, <int>[0, 2]);
    });

    test('confidence threshold membuang skor rendah', () {
      final boxes = Float32List.fromList(<double>[0, 0, 0.5, 0.5]);
      final kept = AizooNms.suppress(
        boxes: boxes,
        scores: <double>[0.4],
        confidenceThreshold: 0.5,
      );
      expect(kept, isEmpty);
    });
  });

  group('AizooPreprocessor', () {
    test('menghasilkan input 260x260x3 dengan nilai 0..1', () {
      final rgb = Uint8List.fromList(<int>[
        255,
        0,
        0,
        255,
        0,
        0,
        255,
        0,
        0,
        255,
        0,
        0,
      ]);
      final input = const AizooPreprocessor().preprocess(rgb, 2, 2);
      expect(input.length, 260 * 260 * 3);
      expect(input[0], closeTo(1.0, 1e-6));
      expect(input[1], closeTo(0.0, 1e-6));
      expect(input[2], closeTo(0.0, 1e-6));
      expect(input.reduce(math.max), lessThanOrEqualTo(1.0));
      expect(input.reduce(math.min), greaterThanOrEqualTo(0.0));
    });

    test('menolak frame yang tidak lengkap', () {
      expect(
        () => const AizooPreprocessor().preprocess(Uint8List(3), 2, 2),
        throwsArgumentError,
      );
    });
  });
}
