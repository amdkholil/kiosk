// ignore_for_file: avoid_print

// Jalankan manual:
//   fvm flutter test test/features/face/data/aizoo_benchmark.dart
//
// Opsional, uji gambar nyata dan bandingkan pipeline lama:
//   AIZOO_BENCH_IMAGE=/path/foto.jpg AIZOO_BENCH_COMPARE=1 \
//     fvm flutter test test/features/face/data/aizoo_benchmark.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rebuild_flutter/features/face/data/aizoo_anchors.dart';
import 'package:rebuild_flutter/features/face/data/aizoo_face_mask_detector.dart';
import 'package:rebuild_flutter/features/face/data/aizoo_nms.dart';
import 'package:rebuild_flutter/features/face/data/aizoo_preprocessor.dart';
import 'package:rebuild_flutter/features/face/data/tflite_face_detector.dart';
import 'package:rebuild_flutter/features/face/data/tflite_lower_face_classifier.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';

import 'aizoo_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'benchmark AIZOO face-mask',
    () async {
      const width = 640;
      const height = 480;
      final rgb = Uint8List(width * height * 3);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final offset = (y * width + x) * 3;
          rgb[offset] = (x * 255 ~/ width);
          rgb[offset + 1] = (y * 255 ~/ height);
          rgb[offset + 2] = 128;
        }
      }

      final loadWatch = Stopwatch()..start();
      final detector = AizooFaceMaskDetector();
      await detector.load();
      loadWatch.stop();
      print('load: ${loadWatch.elapsedMilliseconds} ms');

      const preprocessor = AizooPreprocessor();
      final preprocessWatch = Stopwatch()..start();
      final preprocessed = preprocessor.preprocess(rgb, width, height);
      preprocessWatch.stop();
      print('preprocess: ${preprocessWatch.elapsedMicroseconds / 1000} ms');
      expect(preprocessed.length, 260 * 260 * 3);

      // Warm-up agar JIT/allocator tidak masuk sampel pertama.
      await detector.detectRgb(rgb: rgb, width: width, height: height);

      const iterations = 20;
      final totalWatch = Stopwatch()..start();
      var detectionCount = 0;
      for (var index = 0; index < iterations; index++) {
        final detections = await detector.detectRgb(
          rgb: rgb,
          width: width,
          height: height,
        );
        detectionCount = detections.length;
      }
      totalWatch.stop();
      final totalMs = totalWatch.elapsedMicroseconds / 1000 / iterations;
      print('detect total: ${totalMs.toStringAsFixed(2)} ms/frame');
      print('detections on synthetic frame: $detectionCount');

      final anchors = AizooAnchors.generate();
      final raw = List<double>.filled(AizooAnchors.anchorCount * 4, 0);
      final scores = Float64List(AizooAnchors.anchorCount);
      for (var index = 0; index < scores.length; index++) {
        scores[index] = index % 100 == 0 ? 0.9 : 0.01;
      }
      final geometryWatch = Stopwatch()..start();
      final decoded = AizooAnchors.decode(anchors, raw);
      AizooNms.suppress(
        boxes: decoded,
        scores: scores,
        confidenceThreshold: 0.5,
        iouThreshold: 0.4,
      );
      geometryWatch.stop();
      print('decode+NMS: ${geometryWatch.elapsedMicroseconds / 1000} ms');

      final imagePath = Platform.environment['AIZOO_BENCH_IMAGE'];
      if (imagePath != null && imagePath.isNotEmpty) {
        final file = File(imagePath);
        if (!file.existsSync()) {
          print('sample image tidak ditemukan: $imagePath');
        } else {
          final decodedImage = img.decodeImage(file.readAsBytesSync());
          if (decodedImage == null) {
            print('sample image gagal di-decode: $imagePath');
          } else {
            final sample = decodedImage.getBytes(order: img.ChannelOrder.rgb);
            final watch = Stopwatch()..start();
            final detections = await detector.detectRgb(
              rgb: sample,
              width: decodedImage.width,
              height: decodedImage.height,
            );
            watch.stop();
            print(
              'sample ${decodedImage.width}x${decodedImage.height}: '
              '${watch.elapsedMicroseconds / 1000} ms, '
              '${detections.length} deteksi',
            );
            for (final detection in detections.take(5)) {
              print(
                '  ${detection.label?.name} '
                'conf=${detection.confidence.toStringAsFixed(3)} '
                'box=(${detection.box.left.toStringAsFixed(3)},'
                '${detection.box.top.toStringAsFixed(3)})-'
                '(${detection.box.right.toStringAsFixed(3)},'
                '${detection.box.bottom.toStringAsFixed(3)})',
              );
            }
            final maxBox = detections.fold<double>(
              0,
              (value, item) => math.max(value, item.box.width),
            );
            expect(maxBox, greaterThanOrEqualTo(0));

            if (Platform.environment['AIZOO_BENCH_COMPARE'] == '1') {
              final grayImage = img.grayscale(decodedImage);
              final grayPixels = grayImage.getBytes(
                order: img.ChannelOrder.red,
              );
              final gray = GrayImage(
                width: decodedImage.width,
                height: decodedImage.height,
                pixels: Uint8List.fromList(grayPixels),
              );
              final faceDetector = TfliteFaceDetector();
              final maskClassifier = TfliteLowerFaceClassifier();
              final warmupObservation = await faceDetector.detect(gray);
              if (warmupObservation.box != null) {
                await maskClassifier.classifyRgb(
                  rgb: sample,
                  width: decodedImage.width,
                  height: decodedImage.height,
                  box: warmupObservation.box!,
                );
              }
              final currentWatch = Stopwatch()..start();
              final detectWatch = Stopwatch()..start();
              final observation = await faceDetector.detect(gray);
              detectWatch.stop();
              final maskWatch = Stopwatch()..start();
              final box = observation.box;
              if (box != null) {
                await maskClassifier.classifyRgb(
                  rgb: sample,
                  width: decodedImage.width,
                  height: decodedImage.height,
                  box: box,
                );
              }
              maskWatch.stop();
              currentWatch.stop();
              print(
                'current pipeline: total '
                '${currentWatch.elapsedMicroseconds / 1000} ms, '
                'face ${detectWatch.elapsedMicroseconds / 1000} ms, '
                'mask ${maskWatch.elapsedMicroseconds / 1000} ms',
              );
              await faceDetector.dispose();
              await maskClassifier.dispose();
            }
          }
        }
      }

      await detector.dispose();
    },
    timeout: const Timeout(Duration(seconds: 120)),
    skip: ensureAizooNativeLibrary()
        ? false
        : 'Library TFLite native tidak tersedia untuk flutter test',
  );
}
