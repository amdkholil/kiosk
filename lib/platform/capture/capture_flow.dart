import 'dart:convert';

import '../../domain/checkin/kiosk_controller.dart';
import '../../domain/checkin/kiosk_state.dart';
import '../../domain/face/face_landmark_detector.dart';
import '../camera/camera_service.dart';

class CaptureFlow {
  CaptureFlow({
    required this.controller,
    required this.camera,
    required this.detector,
  });

  final KioskController controller;
  final CameraService camera;
  final FaceLandmarkDetector detector;

  Future<void> captureAndSubmit() async {
    if (controller.phase != KioskPhase.capturing) {
      return;
    }
    try {
      final capture = await camera.capture();
      final observation = await detector.detect(capture.gray);
      await controller.submitCapture(
        observation: observation,
        photoBase64: base64Encode(capture.photo.bytes),
        capturedAt: capture.capturedAt,
      );
    } on FaceDetectorUnavailableException catch (error) {
      controller.reportCaptureError(error.message);
    } catch (error) {
      controller.reportCaptureError('Failed to capture photo: $error');
    }
  }
}
