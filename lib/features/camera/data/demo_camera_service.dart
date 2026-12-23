import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../core/ui/theme/kiosk_theme.dart';
import '../domain/camera_frame.dart';
import '../../face/domain/gray_image.dart';
import '../domain/camera_service.dart';

class DemoCameraService implements CameraService {
  final _DemoNotifier _notifier = _DemoNotifier();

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
  Future<void> dispose() async {
    _notifier.dispose();
  }

  @override
  CameraLiveFrame? latestFrame() => null;

  @override
  Widget buildPreview() {
    return const _DemoCameraPreview();
  }

  @override
  Future<CameraCapture> capture({bool includeGray = true}) async {
    final image = _buildImage();
    return CameraCapture(
      photo: CapturedPhoto(
        bytes: img.encodeJpg(image, quality: 85),
        mimeType: 'image/jpeg',
      ),
      gray: includeGray
          ? GrayImage.filled(
              width: image.width,
              height: image.height,
              value: 128,
            )
          : null,
      capturedAt: DateTime.now(),
    );
  }

  img.Image _buildImage() {
    const width = 640;
    const height = 480;
    final image = img.Image(width: width, height: height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final dx = (x - 320) / 150;
        final dy = (y - 220) / 190;
        final insideFace = dx * dx + dy * dy <= 1;
        if (insideFace) {
          image.setPixelRgb(x, y, 220, 180, 150);
        } else {
          image.setPixelRgb(x, y, 20, 24, 32);
        }
      }
    }
    _drawEye(image, 270, 205);
    _drawEye(image, 370, 205);
    for (var x = -50; x <= 50; x++) {
      final px = 320 + x;
      final py = 300 + (x * x / 2500 * 20).round();
      _setPixel(image, px, py, 120, 40, 40);
    }
    return image;
  }

  void _drawEye(img.Image image, int centerX, int centerY) {
    for (var y = -12; y <= 12; y++) {
      for (var x = -24; x <= 24; x++) {
        final inside = (x * x) / (24 * 24) + (y * y) / (12 * 12) <= 1;
        if (inside) {
          _setPixel(image, centerX + x, centerY + y, 40, 30, 25);
        }
      }
    }
  }

  void _setPixel(img.Image image, int x, int y, int r, int g, int b) {
    if (x < 0 || x >= image.width || y < 0 || y >= image.height) {
      return;
    }
    image.setPixelRgb(x, y, r, g, b);
  }
}

class _DemoNotifier extends ChangeNotifier {}

class _DemoCameraPreview extends StatelessWidget {
  const _DemoCameraPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('demo-camera-preview'),
      decoration: BoxDecoration(
        color: KioskTheme.of(context).demoBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.face_retouching_natural,
              size: 96,
              color: Colors.cyanAccent,
            ),
            SizedBox(height: 12),
            Text(
              'Demo Camera (Linux)',
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}
