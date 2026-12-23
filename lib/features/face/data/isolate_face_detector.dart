import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart' as tfl;

import '../domain/blaze_face_post_processor.dart';
import '../domain/eye_visibility.dart';
import '../domain/face_landmark_detector.dart';
import '../domain/face_observation.dart';
import '../domain/gray_image.dart';
import '../domain/lower_face_classifier.dart';
import 'tflite_face_detector.dart';
import 'tflite_lower_face_classifier.dart';

/// Detektor wajah yang menjalankan inferensi TFLite di worker isolate.
///
/// Jalur utama: model dimuat sebagai bytes di isolate UI (jalur asset yang
/// terbukti), lalu dikirim ke worker yang membuat interpreter miliknya
/// sendiri. Preprocess, invoke, dan NMS decode berjalan di worker; main
/// isolate hanya membangun [FaceObservation] dari hasil ringan.
///
/// [detect] memakai frame gray siap pakai (loop live, tanpa mask).
/// [detectPhoto] memakai JPEG bytes: worker decode sekali lalu turunkan gray
/// (BlazeFace) + RGB (mask) dari hasil yang sama, sehingga main isolate tidak
/// decode dan tidak invoke apa pun di jalur capture.
///
/// Jika spawn isolate gagal, otomatis fallback ke detector + classifier
/// langsung (perilaku lama) agar kiosk tetap berjalan.
class IsolateFaceDetector implements FaceLandmarkDetector {
  IsolateFaceDetector({
    this.modelAsset = 'assets/models/face_detection_short_range.tflite',
    this.scoreThreshold = 0.5,
    this.iouThreshold = 0.3,
    this.maskModelAsset = 'assets/models/face_mask.tflite',
    this.maskThreshold = 0.6,
    this.eyeHeuristic = const EyeVisibilityHeuristic(),
    this.requestTimeout = const Duration(seconds: 10),
  });

  final String modelAsset;
  final double scoreThreshold;
  final double iouThreshold;
  final String maskModelAsset;
  final double maskThreshold;
  final EyeVisibilityHeuristic eyeHeuristic;
  final Duration requestTimeout;

  Isolate? _isolate;
  SendPort? _workerPort;
  ReceivePort? _handshakePort;
  Future<void>? _loading;
  Future<void> _tail = Future<void>.value();
  TfliteFaceDetector? _fallbackDetect;
  TfliteLowerFaceClassifier? _fallbackMask;
  bool _disposed = false;

  @override
  Future<FaceObservation> detect(GrayImage image) {
    _throwIfDisposed();
    return _enqueue(() {
      _throwIfDisposed();
      return _detect(image);
    });
  }

  /// Deteksi + klasifikasi masker dari JPEG bytes untuk jalur capture.
  ///
  /// Observasi yang dikembalikan sudah memuat `lowerFaceVisibility`
  /// (null bila wajah tak terdeteksi atau masker tak dapat dinilai,
  /// sama seperti jalur lama).
  Future<FaceObservation> detectPhoto(Uint8List jpegBytes) {
    _throwIfDisposed();
    return _enqueue(() {
      _throwIfDisposed();
      return _detectPhoto(jpegBytes);
    });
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
    final fallback = _fallbackDetect;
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

  Future<FaceObservation> _detectPhoto(Uint8List jpegBytes) async {
    await _ensureReady();
    final fallbackDetect = _fallbackDetect;
    final fallbackMask = _fallbackMask;
    if (fallbackDetect != null) {
      return _fallbackPhoto(fallbackDetect, fallbackMask, jpegBytes);
    }
    final worker = _workerPort;
    if (worker == null) {
      throw FaceDetectorUnavailableException('Worker wajah belum siap');
    }
    final reply = ReceivePort();
    try {
      worker.send(<String, Object?>{
        'reply': reply.sendPort,
        'jpeg': TransferableTypedData.fromList(<Uint8List>[jpegBytes]),
      });
      final raw = await reply.first.timeout(
        requestTimeout,
        onTimeout: () => throw TimeoutException('Inferensi foto timeout'),
      );
      final map = raw as Map;
      if (map['error'] != null) {
        throw FaceDetectorUnavailableException(map['error'].toString());
      }
      return _toPhotoObservation(map);
    } on TimeoutException {
      throw FaceDetectorUnavailableException(
        'Deteksi foto timeout setelah ${requestTimeout.inSeconds}s',
      );
    } finally {
      reply.close();
    }
  }

  /// Alur fallback: sama persis dengan jalur lama (decode + mask di main).
  Future<FaceObservation> _fallbackPhoto(
    TfliteFaceDetector detector,
    TfliteLowerFaceClassifier? classifier,
    Uint8List jpegBytes,
  ) async {
    final decoded = img.decodeImage(jpegBytes);
    if (decoded == null) {
      throw FaceDetectorUnavailableException('Gagal decode foto');
    }
    var observation = await detector.detect(_grayFrom(decoded));
    final box = observation.box;
    final mask = classifier;
    if (mask != null && observation.faceDetected && box != null) {
      try {
        final classification = await mask.classifyRgb(
          rgb: decoded.getBytes(order: img.ChannelOrder.rgb),
          width: decoded.width,
          height: decoded.height,
          box: box,
        );
        observation = observation.withLowerFaceVisibility(
          classification.visibility,
        );
      } catch (_) {
        // Masker opsional; gate akan memberi peringatan bila tidak tersedia.
      }
    }
    return observation;
  }

  GrayImage _grayFrom(img.Image decoded) {
    final pixels = Uint8List(decoded.width * decoded.height);
    final rgb = decoded.getBytes(order: img.ChannelOrder.rgb);
    for (var i = 0; i < pixels.length; i++) {
      pixels[i] = (0.299 * rgb[i * 3] + 0.587 * rgb[i * 3 + 1] + 0.114 * rgb[i * 3 + 2])
          .round()
          .clamp(0, 255);
    }
    return GrayImage(
      width: decoded.width,
      height: decoded.height,
      pixels: pixels,
    );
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

  FaceObservation _toPhotoObservation(Map raw) {
    if (raw['faceDetected'] != true) {
      return const FaceObservation(faceDetected: false);
    }
    NormalizedPoint point(List values) => NormalizedPoint(
      (values[0] as num).toDouble(),
      (values[1] as num).toDouble(),
    );
    final box = (raw['box'] as List).map((v) => (v as num).toDouble()).toList();
    final maskIndex = (raw['maskLabel'] as num?)?.toInt();
    final maskLabel =
        maskIndex == null ? null : MaskLabel.values[maskIndex.clamp(0, 2)];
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
      leftEye: point(raw['leftEye'] as List),
      rightEye: point(raw['rightEye'] as List),
      nose: point(raw['nose'] as List),
      mouth: point(raw['mouth'] as List),
      leftEyeContrast: (raw['leftContrast'] as num?)?.toDouble(),
      rightEyeContrast: (raw['rightContrast'] as num?)?.toDouble(),
      lowerFaceVisibility: visibilityForMaskLabel(maskLabel),
    );
  }

  Future<void> _ensureReady() async {
    try {
      await (_loading ??= _init());
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }

  void _throwIfDisposed() {
    if (_disposed) {
      throw StateError('IsolateFaceDetector sudah di-dispose');
    }
  }

  Future<void> _init() async {
    _throwIfDisposed();
    if (_fallbackDetect != null || _workerPort != null) {
      return;
    }
    try {
      final blazeBytes = await rootBundle.load(modelAsset);
      _throwIfDisposed();
      final maskBytes = await rootBundle.load(maskModelAsset);
      _throwIfDisposed();
      final handshake = ReceivePort();
      _handshakePort = handshake;
      final isolate = await Isolate.spawn(_faceWorkerEntry, handshake.sendPort);
      _isolate = isolate;
      _throwIfDisposed();
      final first = await handshake.first.timeout(
        const Duration(seconds: 15),
      );
      _throwIfDisposed();
      if (first is! SendPort) {
        throw StateError('Handshake worker gagal');
      }
      final ready = ReceivePort();
      try {
        first.send(<String, Object?>{
          'reply': ready.sendPort,
          'type': 'init',
          'model': TransferableTypedData.fromList(
            <Uint8List>[blazeBytes.buffer.asUint8List()],
          ),
          'maskModel': TransferableTypedData.fromList(
            <Uint8List>[maskBytes.buffer.asUint8List()],
          ),
          'scoreThreshold': scoreThreshold,
          'iouThreshold': iouThreshold,
          'maskThreshold': maskThreshold,
        });
        final result = await ready.first.timeout(
          const Duration(seconds: 30),
        );
        _throwIfDisposed();
        if (result is! Map || result['ok'] != true) {
          throw StateError('Init worker ditolak: $result');
        }
      } finally {
        ready.close();
      }
      _workerPort = first;
    } catch (_) {
      await _killWorker();
      if (_disposed) {
        _throwIfDisposed();
      }
      _fallbackDetect = TfliteFaceDetector(
        modelAsset: modelAsset,
        scoreThreshold: scoreThreshold,
        iouThreshold: iouThreshold,
        eyeHeuristic: eyeHeuristic,
      );
      _fallbackMask = TfliteLowerFaceClassifier(
        modelAsset: maskModelAsset,
        confidenceThreshold: maskThreshold,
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
    if (_disposed) {
      return;
    }
    _disposed = true;
    _loading = null;
    await _killWorker();
    await _fallbackDetect?.dispose();
    _fallbackDetect = null;
    await _fallbackMask?.dispose();
    _fallbackMask = null;
  }
}

/// Entry worker: hidup selama aplikasi, melayani satu request per waktu.
///
/// Pesan init: `{reply, type: 'init', model, maskModel, scoreThreshold,
/// iouThreshold, maskThreshold}`.
/// Pesan detect gray: `{reply, pixels, width, height}` (loop live).
/// Pesan detect foto: `{reply, jpeg}` (jalur capture, termasuk mask).
void _faceWorkerEntry(SendPort mainPort) {
  final inbox = ReceivePort();
  mainPort.send(inbox.sendPort);
  tfl.Interpreter? interpreter;
  tfl.Interpreter? maskInterpreter;
  var inputSize = 128;
  var maskInputSize = 224;
  var maskIsUint8 = false;
  var scoreThreshold = 0.5;
  var iouThreshold = 0.3;
  var maskThreshold = 0.6;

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

  Map<String, Object?> detectFaces(GrayImage image) {
    final active = interpreter;
    if (active == null) {
      throw StateError('Interpreter belum di-init');
    }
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
      return <String, Object?>{'faceDetected': false};
    }
    final face = faces.reduce(
      (a, b) => b.box.area > a.box.area ? b : a,
    );
    final box = layout.mapBox(face.box);
    final keypoints = face.keypoints.map(layout.mapPoint).toList();
    return <String, Object?>{
      'faceDetected': true,
      'score': face.score,
      'sizeRatio': box.width * box.height,
      'box': <double>[box.left, box.top, box.right, box.bottom],
      'leftEye': <double>[keypoints[0].x, keypoints[0].y],
      'rightEye': <double>[keypoints[1].x, keypoints[1].y],
      'nose': <double>[keypoints[2].x, keypoints[2].y],
      'mouth': <double>[keypoints[3].x, keypoints[3].y],
    };
  }

  /// Klasifikasi masker dari citra RGB penuh + box ternormalisasi.
  /// Cerminan `TfliteLowerFaceClassifier.classifyRgb`.
  Map<String, Object?> classifyMask(img.Image rgb, NormalizedBox box) {
    final mask = maskInterpreter;
    if (mask == null) {
      return <String, Object?>{'maskLabel': null, 'maskConfidence': 0.0};
    }
    const margin = 0.2;
    final left = (box.left - margin).clamp(0.0, 1.0);
    final top = (box.top - margin).clamp(0.0, 1.0);
    final right = (box.right + margin).clamp(0.0, 1.0);
    final bottom = (box.bottom + margin).clamp(0.0, 1.0);
    final x = (left * rgb.width).floor();
    final y = (top * rgb.height).floor();
    final cropWidth = ((right - left) * rgb.width).round();
    final cropHeight = ((bottom - top) * rgb.height).round();
    if (cropWidth < 8 || cropHeight < 8) {
      return <String, Object?>{'maskLabel': null, 'maskConfidence': 0.0};
    }
    final cropped = img.copyCrop(
      rgb,
      x: x,
      y: y,
      width: cropWidth,
      height: cropHeight,
    );
    final resized = img.copyResize(
      cropped,
      width: maskInputSize,
      height: maskInputSize,
      interpolation: img.Interpolation.linear,
    );
    final pixels = resized.getBytes(order: img.ChannelOrder.rgb);
    final input = List<Object>.generate(
      1,
      (_) => List<List<Object>>.generate(
        maskInputSize,
        (row) => List<Object>.generate(maskInputSize, (col) {
          final offset = (row * maskInputSize + col) * 3;
          return <Object>[
            for (var channel = 0; channel < 3; channel++)
              maskIsUint8
                  ? pixels[offset + channel]
                  : pixels[offset + channel].toDouble(),
          ];
        }),
      ),
    );
    final output = List<List<double>>.generate(
      1,
      (_) => List<double>.filled(3, 0),
    );
    mask.run(input, output);
    final probabilities = output.first;
    var bestIndex = 0;
    for (var index = 1; index < probabilities.length; index++) {
      if (probabilities[index] > probabilities[bestIndex]) {
        bestIndex = index;
      }
    }
    final confidence = probabilities[bestIndex];
    if (confidence < maskThreshold) {
      return <String, Object?>{'maskLabel': null, 'maskConfidence': confidence};
    }
    return <String, Object?>{
      'maskLabel': bestIndex.clamp(0, 2),
      'maskConfidence': confidence,
    };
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
        final maskTransfer = message['maskModel'];
        if (transfer is! TransferableTypedData ||
            maskTransfer is! TransferableTypedData) {
          throw StateError('Model bytes tidak valid');
        }
        scoreThreshold =
            (message['scoreThreshold'] as num?)?.toDouble() ?? 0.5;
        iouThreshold = (message['iouThreshold'] as num?)?.toDouble() ?? 0.3;
        maskThreshold = (message['maskThreshold'] as num?)?.toDouble() ?? 0.6;
        interpreter?.close();
        maskInterpreter?.close();
        interpreter = tfl.Interpreter.fromBuffer(
          transfer.materialize().asUint8List(),
        );
        final shape = interpreter!.getInputTensor(0).shape;
        if (shape.length >= 3) {
          inputSize = shape[1];
        }
        maskInterpreter = tfl.Interpreter.fromBuffer(
          maskTransfer.materialize().asUint8List(),
        );
        final maskInput = maskInterpreter!.getInputTensor(0);
        final maskShape = maskInput.shape;
        if (maskShape.length >= 3) {
          maskInputSize = maskShape[1];
        }
        maskIsUint8 = maskInput.type == tfl.TensorType.uint8;
        reply.send(<String, Object?>{'ok': true, 'inputSize': inputSize});
        return;
      }
      if (message.containsKey('jpeg')) {
        final transfer = message['jpeg'];
        if (transfer is! TransferableTypedData) {
          throw StateError('JPEG tidak valid');
        }
        final decoded = img.decodeImage(
          transfer.materialize().asUint8List(),
        );
        if (decoded == null) {
          throw const FormatException('Gagal decode foto');
        }
        final grayPixels = Uint8List(decoded.width * decoded.height);
        final rgb = decoded.getBytes(order: img.ChannelOrder.rgb);
        for (var i = 0; i < grayPixels.length; i++) {
          grayPixels[i] =
              (0.299 * rgb[i * 3] + 0.587 * rgb[i * 3 + 1] + 0.114 * rgb[i * 3 + 2])
                  .round()
                  .clamp(0, 255);
        }
        final result = detectFaces(
          GrayImage(
            width: decoded.width,
            height: decoded.height,
            pixels: grayPixels,
          ),
        );
        if (result['faceDetected'] != true) {
          reply.send(result);
          return;
        }
        final rawBox = result['box'] as List;
        final faceBox = NormalizedBox(
          left: (rawBox[0] as num).toDouble(),
          top: (rawBox[1] as num).toDouble(),
          right: (rawBox[2] as num).toDouble(),
          bottom: (rawBox[3] as num).toDouble(),
        );
        final maskResult = classifyMask(decoded, faceBox);
        final heuristic = const EyeVisibilityHeuristic();
        final grayImage = GrayImage(
          width: decoded.width,
          height: decoded.height,
          pixels: grayPixels,
        );
        NormalizedPoint eyePoint(List values) => NormalizedPoint(
          (values[0] as num).toDouble(),
          (values[1] as num).toDouble(),
        );
        final leftEye = eyePoint(result['leftEye'] as List);
        final rightEye = eyePoint(result['rightEye'] as List);
        reply.send(<String, Object?>{
          ...result,
          'leftContrast': heuristic.contrast(grayImage, leftEye),
          'rightContrast': heuristic.contrast(grayImage, rightEye),
          ...maskResult,
        });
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
      reply.send(detectFaces(image));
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
