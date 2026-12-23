import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart' as tfl;

import '../domain/face_observation.dart';
import '../domain/lower_face_classifier.dart';

class TfliteLowerFaceClassifier implements LowerFaceClassifier {
  TfliteLowerFaceClassifier({
    tfl.Interpreter? interpreter,
    this.modelAsset = 'assets/models/face_mask.tflite',
    this.confidenceThreshold = 0.6,
  }) : _interpreter = interpreter;

  final String modelAsset;
  final double confidenceThreshold;
  tfl.Interpreter? _interpreter;
  Future<void>? _loading;
  int _inputSize = 224;
  bool _inputIsUint8 = false;
  bool _disposed = false;

  Future<void> _ensureLoaded() async {
    if (_disposed) {
      throw StateError('Mask classifier sudah di-dispose');
    }
    if (_interpreter != null) {
      return;
    }
    final loading = _loading ??= _loadInterpreter();
    try {
      await loading;
    } catch (_) {
      if (identical(_loading, loading)) {
        _loading = null;
      }
      rethrow;
    }
  }

  Future<void> _loadInterpreter() async {
    final interpreter = await tfl.Interpreter.fromAsset(modelAsset);
    if (_disposed) {
      interpreter.close();
      throw StateError('Mask classifier sudah di-dispose');
    }
    final input = interpreter.getInputTensor(0);
    final shape = input.shape;
    if (shape.length >= 3) {
      _inputSize = shape[1];
    }
    _inputIsUint8 = input.type == tfl.TensorType.uint8;
    _interpreter = interpreter;
  }

  @override
  Future<LowerFaceClassification> classifyRgb({
    required Uint8List rgb,
    required int width,
    required int height,
    required NormalizedBox box,
  }) async {
    await _ensureLoaded();
    final interpreter = _interpreter;
    if (interpreter == null || width <= 0 || height <= 0) {
      return const LowerFaceClassification.unknown(confidence: 0);
    }

    final source = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: rgb.buffer,
      bytesOffset: rgb.offsetInBytes,
      numChannels: 3,
      order: img.ChannelOrder.rgb,
    );

    final margin = 0.2;
    final left = (box.left - margin).clamp(0.0, 1.0);
    final top = (box.top - margin).clamp(0.0, 1.0);
    final right = (box.right + margin).clamp(0.0, 1.0);
    final bottom = (box.bottom + margin).clamp(0.0, 1.0);
    final x = (left * width).floor();
    final y = (top * height).floor();
    final cropWidth = ((right - left) * width).round();
    final cropHeight = ((bottom - top) * height).round();
    if (cropWidth < 8 || cropHeight < 8) {
      return const LowerFaceClassification.unknown(confidence: 0);
    }

    final cropped = img.copyCrop(
      source,
      x: x,
      y: y,
      width: cropWidth,
      height: cropHeight,
    );
    final resized = img.copyResize(
      cropped,
      width: _inputSize,
      height: _inputSize,
      interpolation: img.Interpolation.linear,
    );
    final pixels = resized.getBytes(order: img.ChannelOrder.rgb);

    final input = List<Object>.generate(
      1,
      (_) => List<List<List<Object>>>.generate(
        _inputSize,
        (y) => List<List<Object>>.generate(_inputSize, (x) {
          final offset = (y * _inputSize + x) * 3;
          return <Object>[
            for (var channel = 0; channel < 3; channel++)
              _inputIsUint8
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

    interpreter.run(input, output);
    final probabilities = output.first;
    var bestIndex = 0;
    for (var index = 1; index < probabilities.length; index++) {
      if (probabilities[index] > probabilities[bestIndex]) {
        bestIndex = index;
      }
    }
    final confidence = probabilities[bestIndex];
    if (confidence < confidenceThreshold) {
      return LowerFaceClassification.unknown(confidence: confidence);
    }

    final label = switch (bestIndex) {
      0 => MaskLabel.maskOn,
      1 => MaskLabel.maskIncorrect,
      _ => MaskLabel.noMask,
    };
    return LowerFaceClassification(label: label, confidence: confidence);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _interpreter?.close();
    _interpreter = null;
  }
}
