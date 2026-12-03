import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../camera/data/camera_live_frame_converter.dart';
import '../../camera/domain/camera_service.dart';
import '../domain/face_landmark_detector.dart';
import '../domain/face_observation.dart';
import '../domain/face_visibility.dart';
import '../domain/lower_face_classifier.dart';

enum LiveFaceStatus { noFace, ok, covered }

extension LiveFaceStatusLabel on LiveFaceStatus {
  String get label {
    switch (this) {
      case LiveFaceStatus.noFace:
        return 'NO FACE';
      case LiveFaceStatus.ok:
        return 'FACE OK';
      case LiveFaceStatus.covered:
        return 'FACE COVERED';
    }
  }
}

class LiveFaceState {
  const LiveFaceState({
    this.status = LiveFaceStatus.noFace,
    this.box,
    this.decision,
  });

  final LiveFaceStatus status;
  final NormalizedBox? box;
  final GateDecision? decision;
}

/// Menganalisis frame kamera terbaru maksimal 3 FPS.
///
/// Frame lama tidak diantrekan: setiap tick mengambil frame terbaru dan
/// melewati tick berikutnya jika inferensi sebelumnya masih berjalan.
class FaceMonitor extends ChangeNotifier {
  FaceMonitor({
    required this.camera,
    required this.detector,
    required this.maskClassifier,
    required this.policy,
    this.interval = const Duration(milliseconds: 333),
    CameraLiveFrameConverter converter = const CameraLiveFrameConverter(),
  }) : _converter = converter;

  final CameraService camera;
  final FaceLandmarkDetector detector;
  final LowerFaceClassifier maskClassifier;
  final FaceVisibilityPolicy policy;
  final Duration interval;
  final CameraLiveFrameConverter _converter;

  Timer? _timer;
  bool _running = false;
  bool _processing = false;
  bool _disposed = false;
  LiveFaceState _state = const LiveFaceState();

  LiveFaceState get state => _state;

  bool get previewMirrored => camera.previewMirrored;

  void start() {
    if (_running || _disposed) {
      return;
    }
    _running = true;
    _timer = Timer.periodic(interval, (_) => _tick());
    unawaited(_tick());
  }

  void stop() {
    _running = false;
    _timer?.cancel();
    _timer = null;
    _setState(const LiveFaceState());
  }

  Future<void> _tick() async {
    if (!_running || _processing || _disposed) {
      return;
    }
    final frame = camera.latestFrame();
    if (frame == null) {
      _setState(const LiveFaceState());
      return;
    }

    _processing = true;
    try {
      final gray = _converter.toGray(frame);
      final observation = await detector.detect(gray);
      if (observation.box == null || !observation.faceDetected) {
        _setState(const LiveFaceState());
        return;
      }

      final rgb = _converter.toRgb(frame);
      final classification = await maskClassifier.classifyRgb(
        rgb: rgb,
        width: frame.width,
        height: frame.height,
        box: observation.box!,
      );
      final withMask = observation.withLowerFaceVisibility(
        classification.visibility,
      );
      final decision = policy.evaluate(withMask);
      final eyesPass =
          decision.criteria[FaceCriterion.eyes]?.state == CriterionState.pass;
      final lowerFacePass =
          decision.criteria[FaceCriterion.lowerFace]?.state ==
          CriterionState.pass;
      _setState(
        LiveFaceState(
          status: eyesPass && lowerFacePass
              ? LiveFaceStatus.ok
              : LiveFaceStatus.covered,
          box: withMask.box,
          decision: decision.decision,
        ),
      );
    } catch (_) {
      _setState(const LiveFaceState());
    } finally {
      _processing = false;
    }
  }

  void _setState(LiveFaceState next) {
    if (_disposed) {
      return;
    }
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _running = false;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
