import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/camera/data/camera_live_frame_converter.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_frame.dart';

CameraLiveFrame frameWithPixels(List<List<int>> rgba) {
  final bytes = <int>[];
  for (final pixel in rgba) {
    bytes.addAll(pixel);
  }
  return CameraLiveFrame(
    width: rgba.length,
    height: 1,
    rgbaBytes: Uint8List.fromList(bytes),
    capturedAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  const converter = CameraLiveFrameConverter();

  test('RGBA dikonversi ke grayscale', () {
    final frame = frameWithPixels(<List<int>>[
      <int>[255, 0, 0, 255],
      <int>[0, 255, 0, 255],
      <int>[0, 0, 255, 255],
    ]);

    final gray = converter.toGray(frame);

    expect(gray.width, 3);
    expect(gray.height, 1);
    expect(gray.pixelAt(0, 0), 76);
    expect(gray.pixelAt(1, 0), 150);
    expect(gray.pixelAt(2, 0), 29);
  });

  test('RGBA dikonversi ke RGB tanpa alpha', () {
    final frame = frameWithPixels(<List<int>>[
      <int>[1, 2, 3, 255],
      <int>[4, 5, 6, 255],
    ]);

    expect(converter.toRgb(frame), <int>[1, 2, 3, 4, 5, 6]);
  });

  test('frame tidak lengkap ditolak', () {
    final frame = CameraLiveFrame(
      width: 2,
      height: 1,
      rgbaBytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
      capturedAt: DateTime.utc(2026, 1, 1),
    );

    expect(() => converter.toGray(frame), throwsArgumentError);
  });
}
