import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/face_visibility.dart';

const thresholds = FaceThresholds(
  minFaceSizeRatio: 0.08,
  minDetectionConfidence: 0.5,
  minEyeContrast: 0.15,
  minLowerFaceVisibility: 0.35,
  uncertainBand: 0.6,
);

const policy = FaceVisibilityPolicy(thresholds: thresholds);

FaceObservation observation({
  bool faceDetected = true,
  double confidence = 0.9,
  double size = 0.2,
  double leftContrast = 0.5,
  double rightContrast = 0.5,
  double? lowerFace = 0.9,
  bool withEyes = true,
}) {
  return FaceObservation(
    faceDetected: faceDetected,
    detectionConfidence: confidence,
    faceSizeRatio: size,
    leftEye: withEyes ? const NormalizedPoint(0.35, 0.4) : null,
    rightEye: withEyes ? const NormalizedPoint(0.6, 0.4) : null,
    leftEyeContrast: leftContrast,
    rightEyeContrast: rightContrast,
    lowerFaceVisibility: lowerFace,
  );
}

void main() {
  group('FaceVisibilityPolicy', () {
    test('lulus ketika wajah, mata, dan lower face terlihat', () {
      final result = policy.evaluate(observation());

      expect(result.decision, GateDecision.pass);
      expect(result.feedback, isEmpty);
      expect(result.score, 1);
    });

    test('hijab/peci tetap lulus selama wajah terlihat', () {
      // Policy tidak memeriksa atribut penutup kepala.
      final result = policy.evaluate(observation());

      expect(result.decision, GateDecision.pass);
    });

    test('kacamata bening/photochromic lulus selama mata terlihat', () {
      final result = policy.evaluate(
        observation(leftContrast: 0.2, rightContrast: 0.2),
      );

      expect(result.decision, GateDecision.pass);
    });

    test('masker yang menutup hidung/mulut ditolak', () {
      final result = policy.evaluate(observation(lowerFace: 0.05));

      expect(result.decision, GateDecision.fail);
      expect(
        result.feedback.join(' '),
        contains('mask'),
      );
    });

    test('mata yang tidak terlihat ditolak', () {
      final result = policy.evaluate(
        observation(leftContrast: 0.01, rightContrast: 0.01),
      );

      expect(result.decision, GateDecision.fail);
      expect(result.feedback.join(' '), contains('eyes'));
    });

    test('ketiadaan model masker menghasilkan peringatan', () {
      final result = policy.evaluate(observation(lowerFace: null));

      expect(result.decision, GateDecision.warn);
      expect(result.feedback.join(' '), contains('Mask check'));
    });

    test('wajah tidak terdeteksi ditolak', () {
      final result = policy.evaluate(observation(faceDetected: false));

      expect(result.decision, GateDecision.fail);
      expect(result.feedback.join(' '), contains('Face'));
    });

    test('nilai ambigu menghasilkan peringatan', () {
      final result = policy.evaluate(
        observation(leftContrast: 0.1, rightContrast: 0.1),
      );

      expect(result.decision, GateDecision.warn);
      expect(result.feedback, isNotEmpty);
    });

    test('kegagalan ganda dilaporkan bersama', () {
      final result = policy.evaluate(
        observation(
          leftContrast: 0.01,
          rightContrast: 0.01,
          lowerFace: 0.01,
        ),
      );

      expect(result.decision, GateDecision.fail);
      expect(result.feedback.length, greaterThanOrEqualTo(2));
    });
  });
}
