import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart' as tfl;

import '../domain/blaze_face_post_processor.dart';
import '../domain/eye_visibility.dart';
import '../domain/face_landmark_detector.dart';
import '../domain/face_observation.dart';
import '../domain/gray_image.dart';
import 'tflite_face_detector.dart';

/// Detektor wajah yang menjalankan inferensi TFLite di worker isolate.
///
/// Jalur utama: model dimuat sebagai bytes di isolate UI (jalur asset yang
/// terbukti), lalu dikirim ke worker yang membuat interpreter miliknya
/// sendiri. Preprocess, invoke, dan NMS decode berjalan di worker; main
/// isolate hanya membangun [FaceObservation] dari hasil ringan.
///
/// Jika spawn isolate gagal, otomatis fallback ke [TfliteFaceDetector]
/// langsung (perilaku lama) agar kiosk tetap berjalan.
class IsolateFaceDetector implements FaceLandmarkDetector {
  IsolateFaceDetector({
    this.modelAsset = 'assets/models/face_detection_short_range.tflite',
    this.scoreThreshold = 0.5,
    this.iouThreshold = 0.3,
    this.eyeHeuristic = const EyeVisibilityHeuristic(),
    this.requestTimeout = const Duration(seconds: 10),
  });

  final String modelAsset;
  final double scoreThreshold;
  final double iouThreshold;
  final EyeVisibilityHeuristic eyeHeuristic;
  final Duration requestTimeout;

  Isolate? _isolate;
  SendPort? _workerPort;
  ReceivePort? _handshakePort;
  Future<void>? _loading;
  Future<void> _tail = Future<void>.value();
  TfliteFaceDetector? _fallback;
  bool _disposed = false;

  @override
  Future<FaceObservation> detect(GrayImage image) {
    if (_disposed) {
      throw StateError('IsolateFaceDetector sudah di-dispose');
    }
    return _enqueue(() => _detect(image));
  }

  /// Antrekan FIFO: interpreter worker hanya melayani satu request.
  Future<FaceObservation> _enqueue(
    Future<FaceObservation> Function() task,
  ) {
    final next = _tail.then((_) => task());
    _tail = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<FaceObservation> _detect(GrayImage image) async {
    await _ensureReady();
    final fallback = _fallback;
    if (fallback != null) {
      return fallback.detect(image);
    }
    final worker = _workerPort;
    if (worker == null) {
      throw FaceDetectorUnavailableException('Worker wajah belum siap');
    }
    final reply = ReceivePort();
    try {
      worker.send(<String, Object?>{
        'reply': reply.sendPort,
        'pixels': TransferableTypedData.fromList(<Uint8List>[image.pixels]),
        'width': image.width,
        'height': image.height,
      });
      final raw = await reply.first.timeout(
        requestTimeout,
        onTimeout: () => throw TimeoutException('Inferensi wajah timeout'),
      );
      return _toObservation(image, raw as Map);
    } on TimeoutException {
      throw FaceDetectorUnavailableException(
        'Deteksi wajah timeout setelah ${requestTimeout.inSeconds}s',
      );
    } finally {
      reply.close();
    }
  }

  FaceObservation _toObservation(GrayImage image, Map raw) {
    if (raw['faceDetected'] != true) {
      return const FaceObservation(faceDetected: false);
    }
    NormalizedPoint point(List values) => NormalizedPoint(
      (values[0] as num).toDouble(),
      (values[1] as num).toDouble(),
    );
    final box = (raw['box'] as List).map((v) => (v as num).toDouble()).toList();
    final leftEye = point(raw['leftEye'] as List);
    final rightEye = point(raw['rightEye'] as List);
    return FaceObservation(
      faceDetected: true,
      detectionConfidence: (raw['score'] as num).toDouble(),
      faceSizeRatio: (raw['sizeRatio'] as num).toDouble(),
      box: NormalizedBox(
        left: box[0],
        top: box[1],
        right: box[2],
        bottom: box[3],
      ),
      leftEye: leftEye,
      rightEye: rightEye,
      nose: point(raw['nose'] as List),
      mouth: point(raw['mouth'] as List),
      leftEyeContrast: eyeHeuristic.contrast(image, leftEye),
      rightEyeContrast: eyeHeuristic.contrast(image, rightEye),
      lowerFaceVisibility: null,
    );
  }

  Future<void> _ensureReady() {
    return _loading ??= _init();
  }

  Future<void> _init() async {
    if (_fallback != null || _workerPort != null) {
      return;
    }
    try {
      final bytes = await rootBundle.load(modelAsset);
      final handshake = ReceivePort();
      _handshakePort = handshake;
      final isolate = await Isolate.spawn(_faceWorkerEntry, handshake.sendPort);
      _isolate = isolate;
      final first = await handshake.first.timeout(
        const Duration(seconds: 15),
      );
      if (first is! SendPort) {
        throw StateError('Handshake worker gagal');
      }
      final ready = ReceivePort();
      try {
        first.send(<String, Object?>{
          'reply': ready.sendPort,
          'type': 'init',
          'model': TransferableTypedData.fromList(
            <Uint8List>[bytes.buffer.asUint8List()],
          ),
          'scoreThreshold': scoreThreshold,
          'iouThreshold': iouThreshold,
        });
        final result = await ready.first.timeout(
          const Duration(seconds: 30),
        );
        if (result is! Map || result['ok'] != true) {
          throw StateError('Init worker ditolak: $result');
        }
      } finally {
        ready.close();
      }
      _workerPort = first;
    } catch (_) {
      await _killWorker();
      _fallback = TfliteFaceDetector(
        scoreThreshold: scoreThreshold,
        iouThreshold: iouThreshold,
        eyeHeuristic: eyeHeuristic,
      );
    }
  }

  Future<void> _killWorker() async {
    _workerPort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _handshakePort?.close();
    _handshakePort = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    await _killWorker();
    await _fallback?.dispose();
    _fallback = null;
  }
}

/// Entry worker: hidup selama aplikasi, melayani satu request per waktu.
///
/// Pesan init: `{reply, type: 'init', model, scoreThreshold, iouThreshold}`.
/// Pesan detect: `{reply, pixels, width, height}`.
void _faceWorkerEntry(SendPort mainPort) {
  final inbox = ReceivePort();
  mainPort.send(inbox.sendPort);
  tfl.Interpreter? interpreter;
  var inputSize = 128;
  var scoreThreshold = 0.5;
  var iouThreshold = 0.3;

  Float32List preprocess(GrayImage image, _Letterbox layout) {
    final size = layout.inputSize;
    final input = Float32List(size * size * 3)
      ..fillRange(0, size * size * 3, -1);
    for (var y = 0; y < layout.scaledHeight; y++) {
      final sourceY = (y * image.height / layout.scaledHeight).floor().clamp(
        0,
        image.height - 1,
      );
      for (var x = 0; x < layout.scaledWidth; x++) {
        final sourceX = (x * image.width / layout.scaledWidth).floor().clamp(
          0,
          image.width - 1,
        );
        final value = image.pixelAt(sourceX, sourceY) / 127.5 - 1.0;
        final offset = ((layout.offsetY + y) * size + (layout.offsetX + x)) * 3;
        input[offset] = value;
        input[offset + 1] = value;
        input[offset + 2] = value;
      }
    }
    return input;
  }

  inbox.listen((message) {
    if (message is! Map) {
      return;
    }
    final reply = message['reply'];
    if (reply is! SendPort) {
      return;
    }
    try {
      if (message['type'] == 'init') {
        final transfer = message['model'];
        if (transfer is! TransferableTypedData) {
          throw StateError('Model bytes tidak valid');
        }
        scoreThreshold =
            (message['scoreThreshold'] as num?)?.toDouble() ?? 0.5;
        iouThreshold = (message['iouThreshold'] as num?)?.toDouble() ?? 0.3;
        interpreter?.close();
        interpreter = tfl.Interpreter.fromBuffer(
          transfer.materialize().asUint8List(),
        );
        final shape = interpreter!.getInputTensor(0).shape;
        if (shape.length >= 3) {
          inputSize = shape[1];
        }
        reply.send(<String, Object?>{'ok': true, 'inputSize': inputSize});
        return;
      }
      final active = interpreter;
      if (active == null) {
        throw StateError('Interpreter belum di-init');
      }
      final transfer = message['pixels'];
      if (transfer is! TransferableTypedData) {
        throw StateError('Piksel tidak valid');
      }
      final width = (message['width'] as num).toInt();
      final height = (message['height'] as num).toInt();
      final pixels = transfer.materialize().asUint8List();
      final image = GrayImage(width: width, height: height, pixels: pixels);
      final layout = _Letterbox.forImage(image, inputSize);
      final input = preprocess(image, layout);
      final outputTensors = active.getOutputTensors();
      final outputs = <int, Object>{
        for (var i = 0; i < outputTensors.length; i++)
          i: _zeros(outputTensors[i].shape),
      };
      active.runForMultipleInputs(<Object>[_shapeInput(input, inputSize)], outputs);
      final regressorIndex = _tensorIndex(active, 'regressors', 0);
      final classificatorIndex = _tensorIndex(active, 'classificators', 1);
      final faces = BlazeFacePostProcessor(
        scoreThreshold: scoreThreshold,
        iouThreshold: iouThreshold,
      ).decode(
        regressors: _flatten(outputs[regressorIndex]),
        classificators: _flatten(outputs[classificatorIndex]),
        inputSize: inputSize,
      );
      if (faces.isEmpty) {
        reply.send(<String, Object?>{'faceDetected': false});
        return;
      }
      final face = faces.reduce(
        (a, b) => b.box.area > a.box.area ? b : a,
      );
      final box = layout.mapBox(face.box);
      final keypoints = face.keypoints.map(layout.mapPoint).toList();
      reply.send(<String, Object?>{
        'faceDetected': true,
        'score': face.score,
        'sizeRatio': box.width * box.height,
        'box': <double>[box.left, box.top, box.right, box.bottom],
        'leftEye': <double>[keypoints[0].x, keypoints[0].y],
        'rightEye': <double>[keypoints[1].x, keypoints[1].y],
        'nose': <double>[keypoints[2].x, keypoints[2].y],
        'mouth': <double>[keypoints[3].x, keypoints[3].y],
      });
    } catch (error) {
      reply.send(<String, Object?>{'error': error.toString()});
    }
  });
}

class _Letterbox {
  const _Letterbox({
    required this.inputSize,
    required this.scaledWidth,
    required this.scaledHeight,
    required this.offsetX,
    required this.offsetY,
  });

  factory _Letterbox.forImage(GrayImage image, int inputSize) {
    final scale = math.min(inputSize / image.width, inputSize / image.height);
    final scaledWidth =
        (image.width * scale).round().clamp(1, inputSize).toInt();
    final scaledHeight =
        (image.height * scale).round().clamp(1, inputSize).toInt();
    return _Letterbox(
      inputSize: inputSize,
      scaledWidth: scaledWidth,
      scaledHeight: scaledHeight,
      offsetX: (inputSize - scaledWidth) ~/ 2,
      offsetY: (inputSize - scaledHeight) ~/ 2,
    );
  }

  final int inputSize;
  final int scaledWidth;
  final int scaledHeight;
  final int offsetX;
  final int offsetY;

  NormalizedBox mapBox(NormalizedBox box) {
    return NormalizedBox(
      left: _mapX(box.left),
      top: _mapY(box.top),
      right: _mapX(box.right),
      bottom: _mapY(box.bottom),
    );
  }

  NormalizedPoint mapPoint(NormalizedPoint point) {
    return NormalizedPoint(_mapX(point.x), _mapY(point.y));
  }

  double _mapX(double value) {
    return ((value * inputSize - offsetX) / scaledWidth).clamp(0.0, 1.0);
  }

  double _mapY(double value) {
    return ((value * inputSize - offsetY) / scaledHeight).clamp(0.0, 1.0);
  }
}

List<List<List<List<double>>>> _shapeInput(Float32List flat, int size) {
  return List<List<List<List<double>>>>.generate(
    1,
    (_) => List<List<List<double>>>.generate(
      size,
      (y) => List<List<double>>.generate(size, (x) {
        final offset = (y * size + x) * 3;
        return <double>[flat[offset], flat[offset + 1], flat[offset + 2]];
      }),
    ),
  );
}

Object _zeros(List<int> shape) {
  if (shape.isEmpty) {
    return 0.0;
  }
  if (shape.length == 1) {
    return List<double>.filled(shape.first, 0);
  }
  return List<Object>.generate(shape.first, (_) => _zeros(shape.sublist(1)));
}

List<double> _flatten(Object? value) {
  final output = <double>[];
  void walk(Object? node) {
    if (node == null) {
      return;
    }
    if (node is num) {
      output.add(node.toDouble());
      return;
    }
    if (node is List) {
      for (final child in node) {
        walk(child);
      }
    }
  }

  walk(value);
  return output;
}

int _tensorIndex(tfl.Interpreter interpreter, String name, int fallback) {
  try {
    return interpreter.getOutputIndex(name);
  } catch (_) {
    return fallback;
  }
}
