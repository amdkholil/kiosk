import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;

import '../../../core/config/app_config.dart';
import '../domain/camera_frame.dart';
import '../../face/domain/gray_image.dart';
import '../domain/camera_service.dart';

class WindowsCameraService implements CameraService {
  WindowsCameraService({required this.config});

  final AppConfig config;
  final _CameraNotifier _notifier = _CameraNotifier();

  CameraController? _controller;
  String? _errorMessage;
  bool _initializing = false;

  @override
  Listenable get listenable => _notifier;

  @override
  bool get isReady => _controller?.value.isInitialized ?? false;

  @override
  String? get errorMessage => _errorMessage;

  @override
  Future<void> initialize() async {
    if (_initializing || isReady) {
      return;
    }
    _initializing = true;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _errorMessage = 'Camera not found';
        return;
      }
      final index = config.cameraIndex.clamp(0, cameras.length - 1).toInt();
      final controller = CameraController(
        cameras[index],
        _resolutionPreset(config.cameraWidth),
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      _controller = controller;
      _errorMessage = null;
    } on CameraException catch (error) {
      _errorMessage = 'Camera error: ${error.description ?? error.code}';
    } catch (error) {
      _errorMessage = 'Camera error: $error';
    } finally {
      _initializing = false;
      _notifier.notify();
    }
  }

  ResolutionPreset _resolutionPreset(int width) {
    if (width <= 640) {
      return ResolutionPreset.medium;
    }
    if (width <= 1280) {
      return ResolutionPreset.high;
    }
    return ResolutionPreset.veryHigh;
  }

  @override
  Future<CameraCapture> capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      throw StateError('Camera is not ready');
    }
    final file = await controller.takePicture();
    final bytes = await file.readAsBytes();
    return CameraCapture(
      photo: CapturedPhoto(bytes: bytes, mimeType: 'image/jpeg'),
      gray: _decodeGray(bytes),
      capturedAt: DateTime.now(),
    );
  }

  GrayImage _decodeGray(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const FormatException('Failed to decode camera photo');
    }
    final resized = decoded.width > config.cameraWidth
        ? img.copyResize(decoded, width: config.cameraWidth)
        : decoded;
    final grayImage = img.grayscale(resized);
    final raw = grayImage.getBytes();
    final width = grayImage.width;
    final height = grayImage.height;
    final pixels = Uint8List(width * height);
    if (raw.length == pixels.length) {
      pixels.setAll(0, raw);
    } else {
      final stride = raw.length ~/ pixels.length;
      for (var index = 0; index < pixels.length; index++) {
        pixels[index] = raw[index * stride];
      }
    }
    return GrayImage(width: width, height: height, pixels: pixels);
  }

  @override
  Widget buildPreview({BoxFit fit = BoxFit.cover}) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return CameraPreview(controller);
  }

  @override
  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      await controller.dispose();
    }
    _notifier.dispose();
  }
}

class _CameraNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}
