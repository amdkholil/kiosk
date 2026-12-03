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
    final raw = await runner.run(_preprocess(image, inputSize));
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

    final face = faces.first;
    final leftEye = face.keypoints[0];
    final rightEye = face.keypoints[1];
    return FaceObservation(
      faceDetected: true,
      detectionConfidence: face.score,
      faceSizeRatio: face.box.width * face.box.height,
      box: face.box,
      leftEye: leftEye,
      rightEye: rightEye,
      nose: face.keypoints[2],
      mouth: face.keypoints[3],
      leftEyeContrast: eyeHeuristic.contrast(image, leftEye),
      rightEyeContrast: eyeHeuristic.contrast(image, rightEye),
      lowerFaceVisibility: null,
    );
  }

  Future<void> _ensureLoaded() {
    return _loading ??= runner.load();
  }

  Float32List _preprocess(GrayImage image, int size) {
    final input = Float32List(size * size * 3);
    for (var y = 0; y < size; y++) {
      final sourceY = (y * image.height / size).floor().clamp(
        0,
        image.height - 1,
      );
      for (var x = 0; x < size; x++) {
        final sourceX = (x * image.width / size).floor().clamp(
          0,
          image.width - 1,
        );
        final value = image.pixelAt(sourceX, sourceY) / 127.5 - 1.0;
        final offset = (y * size + x) * 3;
        input[offset] = value;
        input[offset + 1] = value;
        input[offset + 2] = value;
      }
    }
    return input;
  }

  Future<void> dispose() => runner.dispose();
}
