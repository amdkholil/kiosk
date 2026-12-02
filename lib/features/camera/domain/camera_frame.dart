import 'dart:typed_data';

import '../../face/domain/gray_image.dart';

class CameraFrame {
  const CameraFrame({required this.gray, required this.capturedAt});

  final GrayImage gray;
  final DateTime capturedAt;
}

class CapturedPhoto {
  const CapturedPhoto({required this.bytes, required this.mimeType});

  final Uint8List bytes;
  final String mimeType;
}

class CameraCapture {
  const CameraCapture({
    required this.photo,
    required this.gray,
    required this.capturedAt,
  });

  final CapturedPhoto photo;
  final GrayImage gray;
  final DateTime capturedAt;
}
