import 'dart:convert';

import 'package:image/image.dart' as img;

import '../../kiosk/presentation/kiosk_cubit.dart';
import '../../kiosk/domain/kiosk_state_machine.dart';
import 'face_landmark_detector.dart';
import 'lower_face_classifier.dart';
import '../../camera/domain/camera_service.dart';

class CaptureFlow {
  CaptureFlow({
    required this.cubit,
    required this.camera,
    required this.detector,
    this.maskClassifier,
  });

  final KioskCubit cubit;
  final CameraService camera;
  final FaceLandmarkDetector detector;
  final LowerFaceClassifier? maskClassifier;

  Future<void> captureAndSubmit() async {
    if (cubit.phase != KioskPhase.capturing &&
        cubit.phase != KioskPhase.checkoutCapturing) {
      return;
    }
    try {
      final capture = await camera.capture();
      var observation = await detector.detect(capture.gray);
      final classifier = maskClassifier;
      final box = observation.box;
      if (classifier != null && observation.faceDetected && box != null) {
        final decoded = img.decodeImage(capture.photo.bytes);
        if (decoded != null) {
          try {
            final classification = await classifier.classifyRgb(
              rgb: decoded.getBytes(order: img.ChannelOrder.rgb),
              width: decoded.width,
              height: decoded.height,
              box: box,
            );
            observation = observation.withLowerFaceVisibility(
              classification.visibility,
            );
          } catch (_) {
            // Masker opsional; gate akan memberi peringatan bila tidak tersedia.
          }
        }
      }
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
