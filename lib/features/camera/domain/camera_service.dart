import 'package:flutter/widgets.dart';

import 'camera_frame.dart';

abstract class CameraService {
  Listenable get listenable;

  Future<void> initialize();

  Future<void> dispose();

  bool get isReady;

  bool get previewMirrored;

  String? get errorMessage;

  Widget buildPreview({BoxFit fit = BoxFit.cover});

  CameraLiveFrame? latestFrame();

  Future<CameraCapture> capture();
}
