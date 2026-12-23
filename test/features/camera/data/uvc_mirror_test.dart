import 'package:flutter_ffi_uvc/flutter_ffi_uvc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/camera/data/uvc_camera_service.dart';

void main() {
  test('unmirroredCaptureTransform mematikan mirror dan mempertahankan orientasi', () {
    const preview = UvcPreviewTransform(
      rotation: 90,
      flipHorizontal: true,
      flipVertical: true,
    );

    final capture = unmirroredCaptureTransform(preview);

    expect(capture.flipHorizontal, isFalse);
    expect(capture.rotation, 90);
    expect(capture.flipVertical, isTrue);
  });
}
