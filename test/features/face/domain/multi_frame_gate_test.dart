import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/face/domain/face_visibility.dart';
import 'package:rebuild_flutter/features/face/domain/multi_frame_gate.dart';

FaceVisibilityResult resultFor(GateDecision decision) {
  final CriterionState state;
  final double score;
  switch (decision) {
    case GateDecision.pass:
      state = CriterionState.pass;
      score = 1;
    case GateDecision.warn:
      state = CriterionState.warn;
      score = 0.5;
    case GateDecision.fail:
      state = CriterionState.fail;
      score = 0;
  }
  return FaceVisibilityResult(
    decision: decision,
    criteria: <FaceCriterion, CriterionResult>{
      FaceCriterion.face: CriterionResult(
        criterion: FaceCriterion.face,
        state: state,
        score: score,
        message: decision.name,
      ),
    },
    feedback: decision == GateDecision.pass
        ? const <String>[]
        : <String>[decision.name],
  );
}

void main() {
  group('MultiFrameGate', () {
    test('mayoritas lulus menghasilkan pass', () {
      final gate = MultiFrameGate(minSamples: 1, passRatio: 0.6);
      for (var i = 0; i < 4; i++) {
        gate.add(resultFor(GateDecision.pass));
      }
      gate.add(resultFor(GateDecision.fail));

      expect(gate.decision?.decision, GateDecision.pass);
    });

    test('mayoritas gagal menghasilkan fail', () {
      final gate = MultiFrameGate(minSamples: 1, passRatio: 0.6);
      for (var i = 0; i < 4; i++) {
        gate.add(resultFor(GateDecision.fail));
      }
      gate.add(resultFor(GateDecision.pass));

      expect(gate.decision?.decision, GateDecision.fail);
    });

    test('campuran ambigu menghasilkan warn', () {
      final gate = MultiFrameGate(minSamples: 1, passRatio: 0.6);
      gate
        ..add(resultFor(GateDecision.pass))
        ..add(resultFor(GateDecision.pass))
        ..add(resultFor(GateDecision.warn))
        ..add(resultFor(GateDecision.warn))
        ..add(resultFor(GateDecision.warn));

      expect(gate.decision?.decision, GateDecision.warn);
    });

    test('belum cukup sampel menghasilkan null', () {
      final gate = MultiFrameGate(minSamples: 3);
      gate
        ..add(resultFor(GateDecision.pass))
        ..add(resultFor(GateDecision.pass));

      expect(gate.decision, isNull);
    });

    test('frame terbaik dipilih berdasarkan skor dan ketajaman', () {
      final gate = MultiFrameGate();
      gate
        ..add(resultFor(GateDecision.pass), sharpness: 0)
        ..add(resultFor(GateDecision.pass), sharpness: 1);

      expect(gate.bestSample?.sharpness, 1);
    });

    test('sampel lama dibuang sesuai jendela waktu', () {
      final gate = MultiFrameGate(window: const Duration(seconds: 1));
      final start = DateTime.utc(2026, 1, 1, 10);
      gate.add(resultFor(GateDecision.pass), at: start);
      gate.add(
        resultFor(GateDecision.pass),
        at: start.add(const Duration(seconds: 3)),
      );

      expect(gate.samples, hasLength(1));
    });

    test('clear mengosongkan sampel', () {
      final gate = MultiFrameGate();
      gate.add(resultFor(GateDecision.pass));
      gate.clear();

      expect(gate.samples, isEmpty);
      expect(gate.decision, isNull);
    });
  });
}
