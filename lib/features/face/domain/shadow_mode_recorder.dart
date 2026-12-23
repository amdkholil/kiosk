import '../../../core/logging/redacting_logger.dart';
import 'face_visibility.dart';

class ShadowRecord {
  const ShadowRecord({
    required this.nomorVisit,
    required this.at,
    required this.decision,
    required this.score,
    required this.wouldBlock,
    required this.overridden,
    required this.feedback,
  });

  final String nomorVisit;
  final DateTime at;
  final GateDecision decision;
  final double score;
  final bool wouldBlock;
  final bool overridden;
  final List<String> feedback;
}

class ShadowModeRecorder {
  ShadowModeRecorder({
    required this.logger,
    this.enabled = true,
    this.maxRecords = 200,
  });

  final RedactingLogger logger;
  final bool enabled;
  final int maxRecords;
  final List<ShadowRecord> records = <ShadowRecord>[];

  void record({
    required String nomorVisit,
    required FaceVisibilityResult result,
    required DateTime at,
    required bool wouldBlock,
    bool overridden = false,
  }) {
    if (!enabled) {
      return;
    }
    records.add(
      ShadowRecord(
        nomorVisit: nomorVisit,
        at: at,
        decision: result.decision,
        score: result.score,
        wouldBlock: wouldBlock,
        overridden: overridden,
        feedback: result.feedback,
      ),
    );
    if (records.length > maxRecords) {
      records.removeRange(0, records.length - maxRecords);
    }
    logger.info(
      'face_gate_shadow',
      data: <String, Object?>{
        'nomor_visit': nomorVisit,
        'decision': result.decision.name,
        'score': double.parse(result.score.toStringAsFixed(3)),
        'would_block': wouldBlock,
        'overridden': overridden,
        'feedback': result.feedback.join(' | '),
      },
    );
  }
}
