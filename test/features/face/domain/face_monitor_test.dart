import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_frame.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_service.dart';
import 'package:rebuild_flutter/features/face/domain/face_landmark_detector.dart';
import 'package:rebuild_flutter/features/face/domain/face_monitor.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';

class FakeCamera implements CameraService {
  final ChangeNotifier _notifier = ChangeNotifier();

  @override
  Listenable get listenable => _notifier;

  @override
  bool get isReady => true;

  @override
  bool get isPreviewing => true;

  @override
  Future<void> activatePreview() async {}

  @override
  Future<void> deactivatePreview() async {}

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
  Widget buildPreview() => const SizedBox();

  @override
  Future<CameraCapture> capture({bool includeGray = true}) async => CameraCapture(
    photo: CapturedPhoto(bytes: Uint8List(0), mimeType: 'image/jpeg'),
    gray: GrayImage.filled(width: 2, height: 2, value: 128),
    capturedAt: DateTime.utc(2026, 1, 1),
  );
}

class _DeferredDetector implements FaceLandmarkDetector {
  final Completer<FaceObservation> completer = Completer<FaceObservation>();

  @override
  Future<FaceObservation> detect(GrayImage image) => completer.future;
}

class FakeDetector implements FaceLandmarkDetector {
  FakeDetector({this.faceDetected = true});

  final bool faceDetected;

  @override
  Future<FaceObservation> detect(GrayImage image) async {
    return FaceObservation(
      faceDetected: faceDetected,
      detectionConfidence: faceDetected ? 0.9 : 0,
      faceSizeRatio: faceDetected ? 0.2 : 0,
      box: faceDetected
          ? const NormalizedBox(left: 0.1, top: 0.1, right: 0.9, bottom: 0.9)
          : null,
      leftEye: faceDetected ? const NormalizedPoint(0.3, 0.4) : null,
      rightEye: faceDetected ? const NormalizedPoint(0.7, 0.4) : null,
      leftEyeContrast: faceDetected ? 0.5 : null,
      rightEyeContrast: faceDetected ? 0.5 : null,
      lowerFaceVisibility: null,
    );
  }
}

void main() {
  test('FACE DETECTED dan box ketika wajah terdeteksi', () async {
    final monitor = FaceMonitor(
      camera: FakeCamera(),
      detector: FakeDetector(),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(monitor.state.status, LiveFaceStatus.detected);
    expect(monitor.state.box, isNotNull);
    monitor.stop();
  });

  test('NO FACE ketika wajah tidak terdeteksi', () async {
    final monitor = FaceMonitor(
      camera: FakeCamera(),
      detector: FakeDetector(faceDetected: false),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(monitor.state.status, LiveFaceStatus.noFace);
    expect(monitor.state.box, isNull);
    monitor.stop();
  });

  test('stop mengembalikan state ke NO FACE', () async {
    final monitor = FaceMonitor(
      camera: FakeCamera(),
      detector: FakeDetector(),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    monitor.stop();

    expect(monitor.state.status, LiveFaceStatus.noFace);
    expect(monitor.state.box, isNull);
  });

  test('hasil deteksi yang selesai setelah stop diabaikan', () async {
    final detector = _DeferredDetector();
    final monitor = FaceMonitor(
      camera: FakeCamera(),
      detector: detector,
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(Duration.zero);
    monitor.stop();
    detector.completer.complete(
      const FaceObservation(
        faceDetected: true,
        detectionConfidence: 0.9,
        faceSizeRatio: 0.2,
        box: NormalizedBox(left: 0.1, top: 0.1, right: 0.9, bottom: 0.9),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(monitor.state.status, LiveFaceStatus.noFace);
    expect(monitor.state.box, isNull);
  });
}
