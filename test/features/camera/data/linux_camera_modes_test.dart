import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ffi_uvc/flutter_ffi_uvc.dart';
import 'package:rebuild_flutter/features/camera/data/linux_camera_modes.dart';

UvcCameraMode mode(String format, int width, int height, {int fps = 30}) {
  return UvcCameraMode(
    frameFormat: 0,
    formatName: format,
    width: width,
    height: height,
    fps: fps,
  );
}

void main() {
  test('MJPEG diprioritaskan sebelum format uncompressed', () {
    final ordered = orderLinuxCameraModes(
      <UvcCameraMode>[mode('YUYV', 640, 480), mode('MJPEG', 1280, 720)],
      targetWidth: 640,
      targetHeight: 480,
    );

    expect(ordered.first.formatName, 'MJPEG');
  });

  test('mode terdekat ke target dipilih lebih dulu', () {
    final ordered = orderLinuxCameraModes(
      <UvcCameraMode>[
        mode('MJPEG', 1920, 1080),
        mode('MJPEG', 640, 480),
        mode('MJPEG', 1280, 720),
      ],
      targetWidth: 640,
      targetHeight: 480,
    );

    expect(ordered.first.width, 640);
    expect(ordered.first.height, 480);
  });

  test('frame rate lebih tinggi menang saat resolusi sama', () {
    final ordered = orderLinuxCameraModes(
      <UvcCameraMode>[
        mode('MJPEG', 640, 480, fps: 15),
        mode('MJPEG', 640, 480, fps: 30),
      ],
      targetWidth: 640,
      targetHeight: 480,
    );

    expect(ordered.first.fps, 30);
  });

  test('daftar asli tidak diubah', () {
    final original = <UvcCameraMode>[
      mode('YUYV', 1920, 1080),
      mode('MJPEG', 640, 480),
    ];
    final before = List<UvcCameraMode>.of(original);

    orderLinuxCameraModes(original, targetWidth: 640, targetHeight: 480);

    expect(original, before);
  });
}
