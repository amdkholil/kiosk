import 'face_observation.dart';
import 'face_visibility.dart';

abstract class FaceVisibilityValidator {
  Future<FaceVisibilityResult> validate(FaceObservation observation);
}

class PolicyFaceVisibilityValidator implements FaceVisibilityValidator {
  const PolicyFaceVisibilityValidator(this.policy);

  final FaceVisibilityPolicy policy;

  @override
  Future<FaceVisibilityResult> validate(FaceObservation observation) async {
    return policy.evaluate(observation);
  }
}
