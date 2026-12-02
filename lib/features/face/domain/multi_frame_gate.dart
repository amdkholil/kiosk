import 'face_visibility.dart';

class FrameSample {
  const FrameSample({
    required this.result,
    required this.at,
    required this.sharpness,
  });

  final FaceVisibilityResult result;
  final DateTime at;
  final double sharpness;

  double get weightedScore => result.score + sharpness.clamp(0, 1) * 0.1;
}

class MultiFrameGate {
  MultiFrameGate({
    this.window = const Duration(milliseconds: 1800),
    this.passRatio = 0.6,
    this.failRatio = 0.6,
    this.minSamples = 1,
  });

  final Duration window;
  final double passRatio;
  final double failRatio;
  final int minSamples;

  final List<FrameSample> _samples = <FrameSample>[];

  List<FrameSample> get samples => List<FrameSample>.unmodifiable(_samples);

  void add(
    FaceVisibilityResult result, {
    DateTime? at,
    double sharpness = 0,
  }) {
    final timestamp = at ?? DateTime.now();
    _samples.add(
      FrameSample(result: result, at: timestamp, sharpness: sharpness),
    );
    _purge(timestamp);
  }

  void clear() {
    _samples.clear();
  }

  void _purge(DateTime reference) {
    _samples.removeWhere(
      (sample) => reference.difference(sample.at) > window,
    );
  }

  FrameSample? get bestSample {
    if (_samples.isEmpty) {
      return null;
    }
    return _samples.reduce(
      (best, current) =>
          current.weightedScore > best.weightedScore ? current : best,
    );
  }

  FaceVisibilityResult? get bestFrame => bestSample?.result;

  FaceVisibilityResult? get decision {
    if (_samples.length < minSamples || _samples.isEmpty) {
      return null;
    }

    final total = _samples.length;
    final passCount = _samples
        .where((sample) => sample.result.decision == GateDecision.pass)
        .length;
    final failCount = _samples
        .where((sample) => sample.result.decision == GateDecision.fail)
        .length;

    final GateDecision overall;
    if (passCount / total >= passRatio) {
      overall = GateDecision.pass;
    } else if (failCount / total >= failRatio) {
      overall = GateDecision.fail;
    } else {
      overall = GateDecision.warn;
    }

    final feedback = <String>{};
    for (final sample in _samples) {
      if (sample.result.decision != GateDecision.pass) {
        feedback.addAll(sample.result.feedback);
      }
    }

    final best = bestSample;
    return FaceVisibilityResult(
      decision: overall,
      criteria: best?.result.criteria ?? const {},
      feedback: feedback.take(3).toList(growable: false),
    );
  }
}
