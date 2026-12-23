import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../camera/data/camera_live_frame_converter.dart';
import '../../camera/domain/camera_service.dart';
import '../domain/face_landmark_detector.dart';
import '../domain/face_observation.dart';

enum LiveFaceStatus { noFace, detected }

extension LiveFaceStatusLabel on LiveFaceStatus {
  String get label {
    switch (this) {
      case LiveFaceStatus.noFace:
        return 'NO FACE';
      case LiveFaceStatus.detected:
        return 'FACE DETECTED';
    }
  }
}

class LiveFaceState {
  const LiveFaceState({
    this.status = LiveFaceStatus.noFace,
    this.box,
    this.leftEye,
    this.rightEye,
    this.nose,
    this.mouth,
  });

  final LiveFaceStatus status;
  final NormalizedBox? box;

  /// Titik landmark ternormalisasi (0..1, ruang yang sama dengan [box]).
  final NormalizedPoint? leftEye;
  final NormalizedPoint? rightEye;
  final NormalizedPoint? nose;
  final NormalizedPoint? mouth;
}

/// Menganalisis frame kamera terbaru maksimal 3 FPS memakai detektor wajah.
///
/// Frame lama tidak diantrekan: setiap tick mengambil frame terbaru dan
/// melewati tick berikutnya jika inferensi sebelumnya masih berjalan.
/// Masker tidak diperiksa di loop live; pemeriksaan itu dilakukan capture gate.
class FaceMonitor extends ChangeNotifier {
  FaceMonitor({
    required this.camera,
    required this.detector,
    this.interval = const Duration(milliseconds: 333),
    CameraLiveFrameConverter converter = const CameraLiveFrameConverter(),
  }) : _converter = converter;

  final CameraService camera;
  final FaceLandmarkDetector detector;
  final Duration interval;
  final CameraLiveFrameConverter _converter;

  Timer? _timer;
  bool _running = false;
  bool _processing = false;
  bool _disposed = false;
  int _generation = 0;
  LiveFaceState _state = const LiveFaceState();

  LiveFaceState get state => _state;

  void start() {
    if (_running || _disposed) {
      return;
    }
    _running = true;
    _generation++;
    _timer = Timer.periodic(interval, (_) => _tick());
    unawaited(_tick());
  }

  void stop() {
    _running = false;
    _generation++;
    _timer?.cancel();
    _timer = null;
    _setState(const LiveFaceState());
  }

  /// Jeda loop tanpa mereset hasil terakhir (dipakai saat capture berjalan).
  void pause() {
    if (!_running) {
      return;
    }
    _running = false;
    _generation++;
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    if (!_running || _processing || _disposed) {
      return;
    }
    final generation = _generation;
    final frame = camera.latestFrame();
    if (frame == null) {
      if (_running && generation == _generation) {
        _setState(const LiveFaceState());
      }
      return;
    }

    _processing = true;
    try {
      final gray = _converter.toGray(frame);
      final observation = await detector.detect(gray);
      if (!_running || _disposed || generation != _generation) {
        return;
      }
      final box = observation.box;
      if (box == null || !observation.faceDetected) {
        _setState(const LiveFaceState());
        return;
      }

      _setState(
        LiveFaceState(
          status: LiveFaceStatus.detected,
          box: box,
          leftEye: observation.leftEye,
          rightEye: observation.rightEye,
          nose: observation.nose,
          mouth: observation.mouth,
        ),
      );
    } catch (_) {
      if (_running && !_disposed && generation == _generation) {
        _setState(const LiveFaceState());
      }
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
