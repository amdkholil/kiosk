import 'package:flutter/widgets.dart';

import 'camera_frame.dart';

abstract class CameraService {
  Listenable get listenable;

  Future<void> initialize();

  Future<void> dispose();

  bool get isReady;

  /// True bila stream preview kamera sedang berjalan.
  bool get isPreviewing;

  /// Menyalakan stream preview tanpa membuka ulang device USB.
  Future<void> activatePreview();

  /// Menghentikan stream preview tanpa menutup device USB.
  Future<void> deactivatePreview();

  String? get errorMessage;

  Widget buildPreview();

  CameraLiveFrame? latestFrame();

  /// [includeGray] false melewati konversi grayscale (dipakai jalur isolate).
  Future<CameraCapture> capture({bool includeGray = true});
}
