import '../../domain/face/face_landmark_detector.dart';
import '../../domain/face/face_observation.dart';
import '../../domain/face/gray_image.dart';

class DemoFaceDetector implements FaceLandmarkDetector {
  const DemoFaceDetector();

  @override
  Future<FaceObservation> detect(GrayImage image) async {
    return const FaceObservation(
      faceDetected: true,
      detectionConfidence: 0.95,
      faceSizeRatio: 0.18,
      leftEye: NormalizedPoint(0.40, 0.42),
      rightEye: NormalizedPoint(0.60, 0.42),
      nose: NormalizedPoint(0.50, 0.52),
      mouth: NormalizedPoint(0.50, 0.62),
      leftEyeContrast: 0.6,
      rightEyeContrast: 0.6,
      lowerFaceVisibility: 1.0,
    );
  }
}
