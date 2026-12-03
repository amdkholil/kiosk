import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_backend.dart';

void main() {
  group('selectCameraBackend', () {
    test('memilih Windows hanya saat bukan mode demo', () {
      expect(
        selectCameraBackend(isWindows: true, isLinux: false, forceDemo: false),
        CameraBackend.windows,
      );
    });

    test('memilih Linux saat bukan Windows dan bukan mode demo', () {
      expect(
        selectCameraBackend(isWindows: false, isLinux: true, forceDemo: false),
        CameraBackend.linux,
      );
    });

    test('mode demo mengalahkan platform', () {
      expect(
        selectCameraBackend(isWindows: true, isLinux: false, forceDemo: true),
        CameraBackend.demo,
      );
      expect(
        selectCameraBackend(isWindows: false, isLinux: true, forceDemo: true),
        CameraBackend.demo,
      );
    });

    test('platform lain memakai demo', () {
      expect(
        selectCameraBackend(isWindows: false, isLinux: false, forceDemo: false),
        CameraBackend.demo,
      );
    });
  });
}
