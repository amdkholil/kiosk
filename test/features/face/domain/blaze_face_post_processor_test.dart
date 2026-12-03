import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/domain/blaze_face_post_processor.dart';

void main() {
  group('BlazeFaceAnchors', () {
    test('menghasilkan 896 anchor untuk input 128', () {
      expect(BlazeFaceAnchors.generate(inputSize: 128), hasLength(896));
    });

    test('anchor pertama berada di tengah sel pertama', () {
      final first = BlazeFaceAnchors.generate(inputSize: 128).first;
      expect(first.xCenter, closeTo(0.5 / 16, 1e-9));
      expect(first.yCenter, closeTo(0.5 / 16, 1e-9));
    });
  });

  group('BlazeFacePostProcessor', () {
    const processor = BlazeFacePostProcessor(
      scoreThreshold: 0.5,
      iouThreshold: 0.3,
    );
    const inputSize = 128;

    List<double> regressorsFor(
      int index, {
      double width = 32,
      double height = 32,
    }) {
      final data = List<double>.filled(896 * 16, 0);
      final offset = index * 16;
      data[offset] = 0; // x center
      data[offset + 1] = 0; // y center
      data[offset + 2] = width; // width in input pixels
      data[offset + 3] = height; // height in input pixels
      return data;
    }

    List<double> scoresFor(int index, {double logit = 10}) {
      final data = List<double>.filled(896, -10);
      data[index] = logit;
      return data;
    }

    int centerAnchorIndex() {
      final anchors = BlazeFaceAnchors.generate(inputSize: inputSize);
      var bestIndex = 0;
      var bestDistance = double.infinity;
      for (var index = 0; index < anchors.length; index++) {
        final anchor = anchors[index];
        final distance =
            (anchor.xCenter - 0.5).abs() + (anchor.yCenter - 0.5).abs();
        if (distance < bestDistance) {
          bestDistance = distance;
          bestIndex = index;
        }
      }
      return bestIndex;
    }

    test('mendekode satu wajah di tengah', () {
      final index = centerAnchorIndex();
      final faces = processor.decode(
        regressors: regressorsFor(index),
        classificators: scoresFor(index),
        inputSize: inputSize,
      );

      expect(faces, hasLength(1));
      expect(faces.single.score, greaterThan(0.99));
      expect(faces.single.box.width, closeTo(0.25, 0.01));
      expect(faces.single.keypoints, hasLength(6));
      expect(faces.single.keypoints.first.x, closeTo(0.5, 0.1));
    });

    test('mengabaikan skor di bawah ambang', () {
      final index = centerAnchorIndex();
      final faces = processor.decode(
        regressors: regressorsFor(index),
        classificators: scoresFor(index, logit: -10),
        inputSize: inputSize,
      );

      expect(faces, isEmpty);
    });

    test('NMS membuang deteksi yang tumpang tindih', () {
      final index = centerAnchorIndex();
      final secondIndex = index + 1;
      final regressors = regressorsFor(index);
      final secondOffset = secondIndex * 16;
      regressors[secondOffset] = 0;
      regressors[secondOffset + 1] = 0;
      regressors[secondOffset + 2] = 32;
      regressors[secondOffset + 3] = 32;
      final scores = scoresFor(index);
      scores[secondIndex] = 9;

      final faces = processor.decode(
        regressors: regressors,
        classificators: scores,
        inputSize: inputSize,
      );

      expect(faces, hasLength(1));
    });

    test('menolak panjang tensor yang tidak sesuai', () {
      expect(
        () => processor.decode(
          regressors: <double>[0],
          classificators: <double>[0],
          inputSize: inputSize,
        ),
        throwsArgumentError,
      );
    });
  });
}
