import 'face_observation.dart';
import 'gray_image.dart';

class FaceDetectorUnavailableException implements Exception {
  FaceDetectorUnavailableException(this.message);

  final String message;

  @override
  String toString() => 'FaceDetectorUnavailableException: $message';
}

abstract class FaceLandmarkDetector {
  Future<FaceObservation> detect(GrayImage image);
}

class UnavailableFaceLandmarkDetector implements FaceLandmarkDetector {
  const UnavailableFaceLandmarkDetector();

  @override
  Future<FaceObservation> detect(GrayImage image) async {
    throw FaceDetectorUnavailableException(
      'Face detection model is unavailable. Run the TFLite spike or '
      'configure a remote validation backend.',
    );
  }
}
