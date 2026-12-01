import 'dart:typed_data';

class FaceDetectorRawOutput {
  const FaceDetectorRawOutput({
    required this.regressors,
    required this.classificators,
  });

  final List<double> regressors;
  final List<double> classificators;
}

abstract class FaceDetectorRunner {
  int get inputSize;

  Future<void> load();

  Future<FaceDetectorRawOutput> run(Float32List input);

  Future<void> dispose();
}
