import 'dart:convert';

import '../../kiosk/presentation/kiosk_cubit.dart';
import '../../kiosk/domain/kiosk_state_machine.dart';
import 'face_landmark_detector.dart';
import '../../camera/domain/camera_service.dart';

class CaptureFlow {
  CaptureFlow({
    required this.cubit,
    required this.camera,
    required this.detector,
  });

  final KioskCubit cubit;
  final CameraService camera;
  final FaceLandmarkDetector detector;

  Future<void> captureAndSubmit() async {
    if (cubit.phase != KioskPhase.capturing) {
      return;
    }
    try {
      final capture = await camera.capture();
      final observation = await detector.detect(capture.gray);
      await cubit.submitCapture(
        observation: observation,
        photoBase64: base64Encode(capture.photo.bytes),
        capturedAt: capture.capturedAt,
      );
    } on FaceDetectorUnavailableException catch (error) {
      cubit.reportCaptureError(error.message);
    } catch (error) {
      cubit.reportCaptureError('Failed to capture photo: $error');
    }
  }
}
