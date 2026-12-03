import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_frame.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_service.dart';
import 'package:rebuild_flutter/features/face/domain/face_landmark_detector.dart';
import 'package:rebuild_flutter/features/face/domain/face_monitor.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/face_visibility.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';
import 'package:rebuild_flutter/features/face/domain/lower_face_classifier.dart';

class FakeCamera implements CameraService {
  final ChangeNotifier _notifier = ChangeNotifier();

  @override
  Listenable get listenable => _notifier;

  @override
  bool get isReady => true;

  @override
  bool get previewMirrored => false;

  @override
  String? get errorMessage => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {}

  @override
  CameraLiveFrame? latestFrame() => CameraLiveFrame(
    width: 2,
    height: 2,
    rgbaBytes: Uint8List.fromList(<int>[
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
      255,
    ]),
    capturedAt: DateTime.utc(2026, 1, 1),
  );

  @override
  Widget buildPreview({BoxFit fit = BoxFit.cover}) => const SizedBox();

  @override
  Future<CameraCapture> capture() async => CameraCapture(
    photo: CapturedPhoto(bytes: Uint8List(0), mimeType: 'image/jpeg'),
    gray: GrayImage.filled(width: 2, height: 2, value: 128),
    capturedAt: DateTime.utc(2026, 1, 1),
  );
}

class FakeDetector implements FaceLandmarkDetector {
  @override
  Future<FaceObservation> detect(GrayImage image) async {
    return const FaceObservation(
      faceDetected: true,
      detectionConfidence: 0.9,
      faceSizeRatio: 0.2,
      box: NormalizedBox(left: 0.1, top: 0.1, right: 0.9, bottom: 0.9),
      leftEye: NormalizedPoint(0.3, 0.4),
      rightEye: NormalizedPoint(0.7, 0.4),
      leftEyeContrast: 0.5,
      rightEyeContrast: 0.5,
      lowerFaceVisibility: null,
    );
  }
}

class FakeMaskClassifier implements LowerFaceClassifier {
  FakeMaskClassifier(this.label);

  MaskLabel? label;

  @override
  Future<LowerFaceClassification> classifyRgb({
    required Uint8List rgb,
    required int width,
    required int height,
    required NormalizedBox box,
  }) async {
    return LowerFaceClassification(label: label, confidence: 0.9);
  }

  @override
  Future<void> dispose() async {}
}

FaceVisibilityPolicy policy() {
  final config = AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://crm.example.com/',
    'username': 'device',
    'password': 'secret',
  });
  return FaceVisibilityPolicy(thresholds: config.thresholds);
}

void main() {
  test('FACE OK ketika wajah, mata, dan no mask', () async {
    final classifier = FakeMaskClassifier(MaskLabel.noMask);
    final monitor = FaceMonitor(
      camera: FakeCamera(),
      detector: FakeDetector(),
      maskClassifier: classifier,
      policy: policy(),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(monitor.state.status, LiveFaceStatus.ok);
    expect(monitor.state.box, isNotNull);
    monitor.stop();
  });

  test('FACE COVERED ketika masker terdeteksi', () async {
    final classifier = FakeMaskClassifier(MaskLabel.maskOn);
    final monitor = FaceMonitor(
      camera: FakeCamera(),
      detector: FakeDetector(),
      maskClassifier: classifier,
      policy: policy(),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(monitor.state.status, LiveFaceStatus.covered);
    expect(monitor.state.decision, GateDecision.fail);
    monitor.stop();
  });
}
