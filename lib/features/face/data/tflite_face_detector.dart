import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/blaze_face_post_processor.dart';
import '../domain/eye_visibility.dart';
import '../domain/face_landmark_detector.dart';
import '../domain/face_observation.dart';
import '../domain/gray_image.dart';
import 'face_detector_runner.dart';
import 'tflite_face_detector_runner.dart';

class TfliteFaceDetector implements FaceLandmarkDetector {
  TfliteFaceDetector({
    FaceDetectorRunner? runner,
    String modelAsset = 'assets/models/face_detection_short_range.tflite',
    this.scoreThreshold = 0.5,
    this.iouThreshold = 0.3,
    this.eyeHeuristic = const EyeVisibilityHeuristic(),
  }) : runner = runner ?? TfliteFaceDetectorRunner(modelAsset: modelAsset);

  final FaceDetectorRunner runner;
  final double scoreThreshold;
  final double iouThreshold;
  final EyeVisibilityHeuristic eyeHeuristic;

  Future<void>? _loading;

  @override
  Future<FaceObservation> detect(GrayImage image) async {
    try {
      await _ensureLoaded();
    } catch (error) {
      throw FaceDetectorUnavailableException(
        'Failed to load face detection model: $error',
      );
    }

    final inputSize = runner.inputSize;
    final layout = _LetterboxLayout.forImage(image, inputSize);
    final raw = await runner.run(_preprocess(image, layout));
    final faces =
        BlazeFacePostProcessor(
          scoreThreshold: scoreThreshold,
          iouThreshold: iouThreshold,
        ).decode(
          regressors: raw.regressors,
          classificators: raw.classificators,
          inputSize: inputSize,
        );

    if (faces.isEmpty) {
      return const FaceObservation(faceDetected: false);
    }

    // Kiosk menghadap satu pengunjung; pilih wajah terbesar agar wajah di
    // latar belakang tidak mengambil alih bounding box.
    final face = faces.reduce(
      (current, candidate) =>
          candidate.box.area > current.box.area ? candidate : current,
    );
    final box = layout.mapBox(face.box);
    final keypoints = face.keypoints.map(layout.mapPoint).toList();
    final leftEye = keypoints[0];
    final rightEye = keypoints[1];
    return FaceObservation(
      faceDetected: true,
      detectionConfidence: face.score,
      faceSizeRatio: box.width * box.height,
      box: box,
      leftEye: leftEye,
      rightEye: rightEye,
      nose: keypoints[2],
      mouth: keypoints[3],
      leftEyeContrast: eyeHeuristic.contrast(image, leftEye),
      rightEyeContrast: eyeHeuristic.contrast(image, rightEye),
      lowerFaceVisibility: null,
    );
  }

  Future<void> _ensureLoaded() async {
    final existing = _loading;
    if (existing != null) {
      return existing;
    }
    final loading = _loading = runner.load();
    try {
      await loading;
    } catch (_) {
      if (identical(_loading, loading)) {
        _loading = null;
      }
      rethrow;
    }
  }

  Float32List _preprocess(GrayImage image, _LetterboxLayout layout) {
    final size = layout.inputSize;
    final input = Float32List(size * size * 3)
      ..fillRange(0, size * size * 3, -1);
    for (var y = 0; y < layout.scaledHeight; y++) {
      final sourceY = (y * image.height / layout.scaledHeight).floor().clamp(
        0,
        image.height - 1,
      );
      for (var x = 0; x < layout.scaledWidth; x++) {
        final sourceX = (x * image.width / layout.scaledWidth).floor().clamp(
          0,
          image.width - 1,
        );
        final value = image.pixelAt(sourceX, sourceY) / 127.5 - 1.0;
        final offset = ((layout.offsetY + y) * size + (layout.offsetX + x)) * 3;
        input[offset] = value;
        input[offset + 1] = value;
        input[offset + 2] = value;
      }
    }
    return input;
  }

  Future<void> dispose() => runner.dispose();
}

/// Letterbox frame ke input persegi tanpa mengubah rasio wajah.
class _LetterboxLayout {
  const _LetterboxLayout({
    required this.inputSize,
    required this.scaledWidth,
    required this.scaledHeight,
    required this.offsetX,
    required this.offsetY,
  });

  factory _LetterboxLayout.forImage(GrayImage image, int inputSize) {
    final scale = math.min(inputSize / image.width, inputSize / image.height);
    final scaledWidth = (image.width * scale)
        .round()
        .clamp(1, inputSize)
        .toInt();
    final scaledHeight = (image.height * scale)
        .round()
        .clamp(1, inputSize)
        .toInt();
    return _LetterboxLayout(
      inputSize: inputSize,
      scaledWidth: scaledWidth,
      scaledHeight: scaledHeight,
      offsetX: (inputSize - scaledWidth) ~/ 2,
      offsetY: (inputSize - scaledHeight) ~/ 2,
    );
  }

  final int inputSize;
  final int scaledWidth;
  final int scaledHeight;
  final int offsetX;
  final int offsetY;

  NormalizedBox mapBox(NormalizedBox box) {
    return NormalizedBox(
      left: _mapX(box.left),
      top: _mapY(box.top),
      right: _mapX(box.right),
      bottom: _mapY(box.bottom),
    );
  }

  NormalizedPoint mapPoint(NormalizedPoint point) {
    return NormalizedPoint(_mapX(point.x), _mapY(point.y));
  }

  double _mapX(double value) {
    return ((value * inputSize - offsetX) / scaledWidth).clamp(0.0, 1.0);
  }

  double _mapY(double value) {
    return ((value * inputSize - offsetY) / scaledHeight).clamp(0.0, 1.0);
  }
}
