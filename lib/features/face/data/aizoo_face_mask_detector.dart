import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart' as tfl;

import '../domain/face_mask_detection.dart';
import '../domain/face_observation.dart';
import '../domain/lower_face_classifier.dart';
import 'aizoo_anchors.dart';
import 'aizoo_nms.dart';
import 'aizoo_preprocessor.dart';

/// Runner Dart untuk model AIZOO FaceMaskDetection.
///
/// Model menghasilkan bounding box dan kelas `Mask`/`NoMask` dalam satu
/// inference. Runner ini tidak bergantung pada widget atau UI sehingga bisa
/// dipindahkan ke worker isolate.
class AizooFaceMaskDetector {
  AizooFaceMaskDetector({
    tfl.Interpreter? interpreter,
    this.modelAsset = 'assets/models/face_mask_detection.tflite',
    this.confidenceThreshold = 0.5,
    this.iouThreshold = 0.4,
    AizooPreprocessor preprocessor = const AizooPreprocessor(),
  }) : _interpreter = interpreter,
       _preprocessor = preprocessor;

  final String modelAsset;
  final double confidenceThreshold;
  final double iouThreshold;
  final AizooPreprocessor _preprocessor;

  tfl.Interpreter? _interpreter;
  int _boxesIndex = 0;
  int _scoresIndex = 1;
  bool _loaded = false;
  bool _disposed = false;
  final Float32List _anchors = AizooAnchors.generate();

  Future<void> load() async {
    if (_disposed) {
      throw StateError('Detector sudah di-dispose');
    }
    if (_loaded) {
      return;
    }
    final interpreter = _interpreter ??= await tfl.Interpreter.fromAsset(
      modelAsset,
    );
    _resolveOutputIndices(interpreter);
    _loaded = true;
  }

  Future<List<FaceMaskDetection>> detectRgb({
    required Uint8List rgb,
    required int width,
    required int height,
  }) async {
    await load();
    final interpreter = _interpreter!;
    final input = _preprocessor.preprocess(rgb, width, height);
    final outputTensors = interpreter.getOutputTensors();
    final outputs = <int, Object>{
      for (var index = 0; index < outputTensors.length; index++)
        index: _zeros(outputTensors[index].shape),
    };

    interpreter.runForMultipleInputs(<Object>[_shapeInput(input)], outputs);

    final boxesRaw = _flatten(outputs[_boxesIndex]);
    final scoresRaw = _flatten(outputs[_scoresIndex]);
    if (boxesRaw.length < AizooAnchors.anchorCount * 4 ||
        scoresRaw.length < AizooAnchors.anchorCount * 2) {
      throw StateError('Output model AIZOO tidak sesuai konfigurasi anchor');
    }

    final boxes = AizooAnchors.decode(_anchors, boxesRaw);
    final scores = Float64List(AizooAnchors.anchorCount);
    final classIndices = Int32List(AizooAnchors.anchorCount);
    for (var index = 0; index < AizooAnchors.anchorCount; index++) {
      final offset = index * 2;
      final maskScore = scoresRaw[offset];
      final noMaskScore = scoresRaw[offset + 1];
      if (noMaskScore > maskScore) {
        scores[index] = noMaskScore;
        classIndices[index] = 1;
      } else {
        scores[index] = maskScore;
        classIndices[index] = 0;
      }
    }

    final kept = AizooNms.suppress(
      boxes: boxes,
      scores: scores,
      confidenceThreshold: confidenceThreshold,
      iouThreshold: iouThreshold,
    );

    return <FaceMaskDetection>[
      for (final index in kept)
        FaceMaskDetection(
          box: NormalizedBox(
            left: boxes[index * 4],
            top: boxes[index * 4 + 1],
            right: boxes[index * 4 + 2],
            bottom: boxes[index * 4 + 3],
          ),
          confidence: scores[index],
          label: classIndices[index] == 0 ? MaskLabel.maskOn : MaskLabel.noMask,
        ),
    ];
  }

  void _resolveOutputIndices(tfl.Interpreter interpreter) {
    final tensors = interpreter.getOutputTensors();
    var boxes = -1;
    var scores = -1;
    for (var index = 0; index < tensors.length; index++) {
      final name = tensors[index].name.toLowerCase();
      if (name.contains('loc')) {
        boxes = index;
      } else if (name.contains('cls') || name.contains('score')) {
        scores = index;
      }
    }
    _boxesIndex = boxes >= 0 ? boxes : 0;
    _scoresIndex = scores >= 0 ? scores : 1;
  }

  List<List<List<List<double>>>> _shapeInput(Float32List flat) {
    const size = AizooPreprocessor.inputSize;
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

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _interpreter?.close();
    _interpreter = null;
    _loaded = false;
  }
}
