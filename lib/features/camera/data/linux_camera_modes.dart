import 'package:flutter_ffi_uvc/flutter_ffi_uvc.dart';

/// Mengurutkan mode kamera Linux agar mode yang paling dekat ke target dipakai
/// lebih dulu, dengan MJPEG diprioritaskan karena lebih hemat bandwidth USB.
List<UvcCameraMode> orderLinuxCameraModes(
  List<UvcCameraMode> modes, {
  required int targetWidth,
  required int targetHeight,
}) {
  final ordered = List<UvcCameraMode>.of(modes);
  ordered.sort((left, right) {
    final leftMjpeg = _isMjpeg(left) ? 0 : 1;
    final rightMjpeg = _isMjpeg(right) ? 0 : 1;
    if (leftMjpeg != rightMjpeg) {
      return leftMjpeg.compareTo(rightMjpeg);
    }

    final leftDistance =
        (left.width - targetWidth).abs() + (left.height - targetHeight).abs();
    final rightDistance =
        (right.width - targetWidth).abs() + (right.height - targetHeight).abs();
    if (leftDistance != rightDistance) {
      return leftDistance.compareTo(rightDistance);
    }

    final leftArea = left.width * left.height;
    final rightArea = right.width * right.height;
    if (leftArea != rightArea) {
      return leftArea.compareTo(rightArea);
    }

    return right.fps.compareTo(left.fps);
  });
  return ordered;
}

bool _isMjpeg(UvcCameraMode mode) {
  final format = mode.formatName.toLowerCase();
  return format.contains('mjpeg') || format.contains('mjpg');
}
