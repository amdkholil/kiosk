import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/data/aizoo_face_mask_detector.dart';
import 'package:rebuild_flutter/features/face/domain/face_mask_detection.dart';

import 'aizoo_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'model AIZOO dapat dimuat dan dijalankan',
    () async {
      final detector = AizooFaceMaskDetector();
      await detector.load();
      final rgb = Uint8List(640 * 480 * 3)..fillRange(0, 640 * 480 * 3, 128);
      final results = await detector.detectRgb(
        rgb: rgb,
        width: 640,
        height: 480,
      );
      expect(results, isA<List<FaceMaskDetection>>());
      await detector.dispose();
    },
    timeout: const Timeout(Duration(seconds: 60)),
    skip: ensureAizooNativeLibrary()
        ? false
        : 'Library TFLite native tidak tersedia untuk flutter test',
  );
}
