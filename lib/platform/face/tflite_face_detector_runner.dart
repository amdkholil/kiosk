import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart' as tfl;

import 'face_detector_runner.dart';

class TfliteFaceDetectorRunner implements FaceDetectorRunner {
  TfliteFaceDetectorRunner({required this.modelAsset});

  final String modelAsset;

  tfl.Interpreter? _interpreter;
  int _inputSize = 128;

  @override
  int get inputSize => _inputSize;

  @override
  Future<void> load() async {
    if (_interpreter != null) {
      return;
    }
    final interpreter = await tfl.Interpreter.fromAsset(modelAsset);
    _interpreter = interpreter;
    final shape = interpreter.getInputTensor(0).shape;
    if (shape.length >= 3) {
      _inputSize = shape[1];
    }
  }

  @override
  Future<FaceDetectorRawOutput> run(Float32List input) async {
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw StateError('Interpreter TFLite belum dimuat');
    }
    final outputTensors = interpreter.getOutputTensors();
    final outputs = <int, Object>{
      for (var index = 0; index < outputTensors.length; index++)
        index: _zeros(outputTensors[index].shape),
    };
    interpreter.runForMultipleInputs(<Object>[_shapeInput(input)], outputs);

    final regressorIndex = _indexOf(interpreter, 'regressors', 0);
    final classificatorIndex = _indexOf(interpreter, 'classificators', 1);
    return FaceDetectorRawOutput(
      regressors: _flatten(outputs[regressorIndex]),
      classificators: _flatten(outputs[classificatorIndex]),
    );
  }

  int _indexOf(tfl.Interpreter interpreter, String name, int fallback) {
    try {
      return interpreter.getOutputIndex(name);
    } catch (_) {
      return fallback;
    }
  }

  List<List<List<List<double>>>> _shapeInput(Float32List flat) {
    final size = _inputSize;
    return List<List<List<List<double>>>>.generate(
      1,
      (_) => List<List<List<double>>>.generate(
        size,
        (y) => List<List<double>>.generate(
          size,
          (x) {
            final offset = (y * size + x) * 3;
            return <double>[flat[offset], flat[offset + 1], flat[offset + 2]];
          },
        ),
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
    return List<Object>.generate(
      shape.first,
      (_) => _zeros(shape.sublist(1)),
    );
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

  @override
  Future<void> dispose() async {
    _interpreter?.close();
    _interpreter = null;
  }
}
