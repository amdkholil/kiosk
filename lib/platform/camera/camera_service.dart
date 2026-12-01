import 'package:flutter/widgets.dart';

import '../../domain/camera/camera_frame.dart';

abstract class CameraService {
  Listenable get listenable;

  Future<void> initialize();

  Future<void> dispose();

  bool get isReady;

  String? get errorMessage;

  Widget buildPreview({BoxFit fit = BoxFit.cover});

  Future<CameraCapture> capture();
}
