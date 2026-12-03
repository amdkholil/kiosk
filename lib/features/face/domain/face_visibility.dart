import '../../../core/config/app_config.dart';
import 'face_observation.dart';

enum FaceCriterion { face, eyes, lowerFace }

enum CriterionState { pass, warn, fail }

enum GateDecision { pass, warn, fail }

class CriterionResult {
  const CriterionResult({
    required this.criterion,
    required this.state,
    required this.score,
    required this.message,
  });

  final FaceCriterion criterion;
  final CriterionState state;
  final double score;
  final String message;
}

class FaceVisibilityResult {
  const FaceVisibilityResult({
    required this.decision,
    required this.criteria,
    required this.feedback,
  });

  final GateDecision decision;
  final Map<FaceCriterion, CriterionResult> criteria;
  final List<String> feedback;

  bool get isBlocking => decision == GateDecision.fail;

  double get score {
    if (criteria.isEmpty) {
      return 0;
    }
    final total = criteria.values
        .map((criterion) => criterion.score)
        .reduce((left, right) => left + right);
    return total / criteria.length;
  }
}

class FaceVisibilityPolicy {
  const FaceVisibilityPolicy({required this.thresholds});

  final FaceThresholds thresholds;

  FaceVisibilityResult evaluate(FaceObservation observation) {
    final criteria = <FaceCriterion, CriterionResult>{
      FaceCriterion.face: _evaluateFace(observation),
      FaceCriterion.eyes: _evaluateEyes(observation),
      FaceCriterion.lowerFace: _evaluateLowerFace(observation),
    };

    final hasFailure = criteria.values.any(
      (item) => item.state == CriterionState.fail,
    );
    final hasWarning = criteria.values.any(
      (item) => item.state == CriterionState.warn,
    );
    final decision = hasFailure
        ? GateDecision.fail
        : hasWarning
        ? GateDecision.warn
        : GateDecision.pass;

    final feedback = criteria.values
        .where((item) => item.state != CriterionState.pass)
        .map((item) => item.message)
        .toList(growable: false);

    return FaceVisibilityResult(
      decision: decision,
      criteria: criteria,
      feedback: feedback,
    );
  }

  CriterionResult _evaluateFace(FaceObservation observation) {
    final minConfidence = thresholds.minDetectionConfidence;
    final minSize = thresholds.minFaceSizeRatio;
    final warnFactor = thresholds.uncertainBand;
    const message =
        'Face not clearly detected. '
        'Position your face in front of the camera.';

    if (!observation.faceDetected ||
        observation.detectionConfidence < minConfidence * warnFactor ||
        observation.faceSizeRatio < minSize * warnFactor) {
      return CriterionResult(
        criterion: FaceCriterion.face,
        state: CriterionState.fail,
        score: 0,
        message: message,
      );
    }
    if (observation.detectionConfidence < minConfidence ||
        observation.faceSizeRatio < minSize) {
      return CriterionResult(
        criterion: FaceCriterion.face,
        state: CriterionState.warn,
        score: 0.5,
        message: message,
      );
    }
    return CriterionResult(
      criterion: FaceCriterion.face,
      state: CriterionState.pass,
      score: 1,
      message: 'Face detected',
    );
  }

  CriterionResult _evaluateEyes(FaceObservation observation) {
    final minContrast = thresholds.minEyeContrast;
    final warnBand = minContrast * thresholds.uncertainBand;
    final left = observation.leftEyeContrast ?? 0;
    final right = observation.rightEyeContrast ?? 0;
    final hasLandmarks =
        observation.leftEye != null && observation.rightEye != null;
    const message =
        'Make sure both eyes are visible. '
        'Remove eye covering or dark glasses.';

    if (!hasLandmarks || left < warnBand || right < warnBand) {
      return CriterionResult(
        criterion: FaceCriterion.eyes,
        state: CriterionState.fail,
        score: 0,
        message: message,
      );
    }
    if (left < minContrast || right < minContrast) {
      return CriterionResult(
        criterion: FaceCriterion.eyes,
        state: CriterionState.warn,
        score: 0.5,
        message: message,
      );
    }
    return CriterionResult(
      criterion: FaceCriterion.eyes,
      state: CriterionState.pass,
      score: 1,
      message: 'Both eyes visible',
    );
  }

  CriterionResult _evaluateLowerFace(FaceObservation observation) {
    final minVisibility = thresholds.minLowerFaceVisibility;
    final warnBand = minVisibility * thresholds.uncertainBand;
    final visibility = observation.lowerFaceVisibility;
    const message = 'Remove mask or covering over nose and mouth.';

    if (visibility == null) {
      return const CriterionResult(
        criterion: FaceCriterion.lowerFace,
        state: CriterionState.warn,
        score: 0.5,
        message:
            'Mask check is not available. '
            'Officer may continue.',
      );
    }

    if (visibility < warnBand) {
      return CriterionResult(
        criterion: FaceCriterion.lowerFace,
        state: CriterionState.fail,
        score: 0,
        message: message,
      );
    }
    if (visibility < minVisibility) {
      return CriterionResult(
        criterion: FaceCriterion.lowerFace,
        state: CriterionState.warn,
        score: 0.5,
        message: message,
      );
    }
    return CriterionResult(
      criterion: FaceCriterion.lowerFace,
      state: CriterionState.pass,
      score: 1,
      message: 'Nose and mouth visible',
    );
  }
}
