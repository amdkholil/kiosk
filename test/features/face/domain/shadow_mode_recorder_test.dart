import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/logging/redacting_logger.dart';
import 'package:rebuild_flutter/features/face/domain/face_visibility.dart';
import 'package:rebuild_flutter/features/face/domain/shadow_mode_recorder.dart';

const warnResult = FaceVisibilityResult(
  decision: GateDecision.warn,
  criteria: <FaceCriterion, CriterionResult>{
    FaceCriterion.eyes: CriterionResult(
      criterion: FaceCriterion.eyes,
      state: CriterionState.warn,
      score: 0.5,
      message: 'Pastikan kedua mata terlihat',
    ),
  },
  feedback: <String>['Pastikan kedua mata terlihat'],
);

void main() {
  test('mencatat keputusan tanpa foto dan kredensial', () {
    final logger = RedactingLogger();
    final recorder = ShadowModeRecorder(logger: logger);

    recorder.record(
      nomorVisit: 'V-001',
      result: warnResult,
      at: DateTime.utc(2026, 1, 1),
      wouldBlock: false,
    );

    expect(recorder.records, hasLength(1));
    expect(recorder.records.single.wouldBlock, isFalse);
    expect(recorder.records.single.decision, GateDecision.warn);
    expect(logger.lines.single, contains('V-001'));
    expect(logger.lines.single, contains('warn'));
    expect(logger.lines.single, isNot(contains('photo')));
  });

  test('tidak mencatat ketika nonaktif', () {
    final logger = RedactingLogger();
    final recorder = ShadowModeRecorder(logger: logger, enabled: false);

    recorder.record(
      nomorVisit: 'V-001',
      result: warnResult,
      at: DateTime.utc(2026, 1, 1),
      wouldBlock: true,
    );

    expect(recorder.records, isEmpty);
    expect(logger.lines, isEmpty);
  });

  test('mencatat override', () {
    final logger = RedactingLogger();
    final recorder = ShadowModeRecorder(logger: logger);

    recorder.record(
      nomorVisit: 'V-002',
      result: warnResult,
      at: DateTime.utc(2026, 1, 1),
      wouldBlock: false,
      overridden: true,
    );

    expect(recorder.records.single.overridden, isTrue);
    expect(logger.lines.single, contains('"overridden":true'));
  });

  test('membatasi jumlah record dan baris log di memori', () {
    final logger = RedactingLogger(maxLines: 2);
    final recorder = ShadowModeRecorder(logger: logger, maxRecords: 2);

    for (var i = 0; i < 5; i++) {
      recorder.record(
        nomorVisit: 'V-$i',
        result: warnResult,
        at: DateTime.utc(2026, 1, 1),
        wouldBlock: false,
      );
    }

    expect(recorder.records, hasLength(2));
    expect(recorder.records.first.nomorVisit, 'V-3');
    expect(recorder.records.last.nomorVisit, 'V-4');
    expect(logger.lines, hasLength(2));
  });
}
