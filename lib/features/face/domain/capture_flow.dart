import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../kiosk/presentation/kiosk_cubit.dart';
import '../../kiosk/domain/kiosk_state_machine.dart';
import '../data/isolate_face_detector.dart';
import 'face_landmark_detector.dart';
import 'face_observation.dart';
import 'gray_image.dart';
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
    if (cubit.phase != KioskPhase.capturing) {
      return;
    }
    try {
      final isolateDetector =
          detector is IsolateFaceDetector ? detector as IsolateFaceDetector : null;
      final capture = await camera.capture(includeGray: isolateDetector == null);
      final observation = isolateDetector != null
          ? await isolateDetector.detectPhoto(capture.photo.bytes)
          : await _detectLegacy(capture.photo.bytes, capture.gray);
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

  /// Jalur lama untuk detector non-isolate (mis. demo): deteksi gray di
  /// main lalu mask menyusul bila tersedia.
  Future<FaceObservation> _detectLegacy(
    Uint8List photoBytes,
    GrayImage? gray,
  ) async {
    final sourceGray = gray;
    if (sourceGray == null) {
      throw StateError('Capture grayscale tidak tersedia untuk detector lama');
    }
    var observation = await detector.detect(sourceGray);
    final classifier = maskClassifier;
    final box = observation.box;
    if (classifier != null && observation.faceDetected && box != null) {
      final decoded = img.decodeImage(photoBytes);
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
    return observation;
  }
}
