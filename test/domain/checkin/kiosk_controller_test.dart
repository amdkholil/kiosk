import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/clock/clock.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/logging/redacting_logger.dart';
import 'package:rebuild_flutter/data/crm/crm_client.dart';
import 'package:rebuild_flutter/domain/checkin/kiosk_controller.dart';
import 'package:rebuild_flutter/domain/checkin/kiosk_state.dart';
import 'package:rebuild_flutter/domain/checkin/visitor.dart';
import 'package:rebuild_flutter/domain/face/face_observation.dart';
import 'package:rebuild_flutter/domain/face/face_visibility.dart';
import 'package:rebuild_flutter/domain/face/multi_frame_gate.dart';
import 'package:rebuild_flutter/domain/face/shadow_mode_recorder.dart';

AppConfig config({bool shadowMode = false}) {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://crm.example.com/',
    'username': 'device',
    'password': 'secret',
    'idle_timeout_ms': 50,
    'shadow_mode': shadowMode,
    'min_validation_frames': 1,
  });
}

VisitorDetail waitingVisitor() => VisitorDetail.fromJson(<String, dynamic>{
      'nomorvisit': 'V-1',
      'status': 'waiting',
      'levelone_validation': true,
      'company': 'DTP',
      'name': 'Budi',
      'visitfordescription': 'Meeting',
    });

VisitorDetail checkedInVisitor() => VisitorDetail.fromJson(<String, dynamic>{
      'nomorvisit': 'V-1',
      'status': 'in',
      'levelone_validation': true,
      'company': 'DTP',
      'name': 'Budi',
      'photo_data': 'old-photo',
      'checkin_at': '2026-01-01T09:00:00.000Z',
    });

VisitorDetail checkedOutVisitor() => VisitorDetail.fromJson(<String, dynamic>{
      'nomorvisit': 'V-1',
      'status': 'out',
      'levelone_validation': true,
    });

class FakeCrm implements CrmClient {
  FakeCrm({required this.detail, this.getError, this.putError});

  VisitorDetail detail;
  CrmException? getError;
  CrmException? putError;
  int getCalls = 0;
  int putCalls = 0;
  final List<StatusUpdate> updates = <StatusUpdate>[];

  @override
  Future<VisitorDetail> getVisitorDetail(
    String code, {
    CancellationToken? cancelToken,
  }) async {
    getCalls++;
    final error = getError;
    if (error != null) {
      throw error;
    }
    return detail;
  }

  @override
  Future<void> updateStatus(
    StatusUpdate update, {
    CancellationToken? cancelToken,
  }) async {
    putCalls++;
    updates.add(update);
    final error = putError;
    if (error != null) {
      throw error;
    }
  }
}

class Harness {
  Harness({
    required VisitorDetail detail,
    bool shadowMode = false,
    bool autoReturn = false,
    CrmException? getError,
    CrmException? putError,
  }) {
    crm = FakeCrm(detail: detail, getError: getError, putError: putError);
    recorder = ShadowModeRecorder(logger: RedactingLogger());
    controller = KioskController(
      config: config(shadowMode: shadowMode),
      crmClient: crm,
      timeSync: TimeSyncService(
        baseClock: FixedClock(DateTime.utc(2026, 1, 1, 10)),
      ),
      policy: const FaceVisibilityPolicy(
        thresholds: FaceThresholds(
          minFaceSizeRatio: 0.08,
          minDetectionConfidence: 0.5,
          minEyeContrast: 0.15,
          minLowerFaceVisibility: 0.35,
          uncertainBand: 0.6,
        ),
      ),
      gate: MultiFrameGate(minSamples: 1, window: const Duration(seconds: 5)),
      shadowRecorder: recorder,
      autoReturnEnabled: autoReturn,
    );
  }

  late final FakeCrm crm;
  late final ShadowModeRecorder recorder;
  late final KioskController controller;
}

FaceObservation passObservation() => const FaceObservation(
      faceDetected: true,
      detectionConfidence: 0.9,
      faceSizeRatio: 0.2,
      leftEye: NormalizedPoint(0.35, 0.4),
      rightEye: NormalizedPoint(0.6, 0.4),
      leftEyeContrast: 0.5,
      rightEyeContrast: 0.5,
      lowerFaceVisibility: 0.9,
    );

FaceObservation warnObservation() => const FaceObservation(
      faceDetected: true,
      detectionConfidence: 0.9,
      faceSizeRatio: 0.2,
      leftEye: NormalizedPoint(0.35, 0.4),
      rightEye: NormalizedPoint(0.6, 0.4),
      leftEyeContrast: 0.1,
      rightEyeContrast: 0.1,
      lowerFaceVisibility: 0.9,
    );

void main() {
  test('scan waiting menghasilkan checkinReady', () async {
    final harness = Harness(detail: waitingVisitor());
    await harness.controller.scan('V-1');

    expect(harness.controller.phase, KioskPhase.checkinReady);
    expect(harness.controller.visitor?.name, 'Budi');
    expect(harness.crm.getCalls, 1);
  });

  test('scan in menghasilkan checkoutReady', () async {
    final harness = Harness(detail: checkedInVisitor());
    await harness.controller.scan('V-1');

    expect(harness.controller.phase, KioskPhase.checkoutReady);
  });

  test('scan out menghasilkan denied', () async {
    final harness = Harness(detail: checkedOutVisitor());
    await harness.controller.scan('V-1');

    expect(harness.controller.phase, KioskPhase.denied);
  });

  test('kegagalan verifikasi menghasilkan error', () async {
    final harness = Harness(
      detail: waitingVisitor(),
      getError: CrmException(
        kind: CrmErrorKind.connection,
        message: 'down',
      ),
    );
    await harness.controller.scan('V-1');

    expect(harness.controller.phase, KioskPhase.error);
    expect(harness.controller.errorMessage, contains('Failed Connect'));
  });

  test('check-in lulus mengirim status in dan foto', () async {
    final harness = Harness(detail: waitingVisitor());
    await harness.controller.scan('V-1');
    harness.controller.requestCheckin();
    expect(harness.controller.phase, KioskPhase.capturing);

    await harness.controller.submitCapture(
      observation: passObservation(),
      photoBase64: 'photo-b64',
    );

    expect(harness.controller.phase, KioskPhase.success);
    expect(harness.crm.updates, hasLength(1));
    final update = harness.crm.updates.single;
    expect(update.status, 'in');
    expect(update.photoData, 'photo-b64');
    expect(update.checkinAt, endsWith('Z'));
    expect(update.checkoutAt, '');
  });

  test('gate gagal tidak mengirim foto ke CRM', () async {
    final harness = Harness(detail: waitingVisitor());
    await harness.controller.scan('V-1');
    harness.controller.requestCheckin();

    await harness.controller.submitCapture(
      observation: const FaceObservation(faceDetected: false),
      photoBase64: 'photo-b64',
    );

    expect(harness.controller.phase, KioskPhase.checkinReady);
    expect(harness.controller.gateResult?.decision, GateDecision.fail);
    expect(harness.crm.putCalls, 0);
  });

  test('hasil ambigu memerlukan override sebelum submit', () async {
    final harness = Harness(detail: waitingVisitor());
    await harness.controller.scan('V-1');
    harness.controller.requestCheckin();
    await harness.controller.submitCapture(
      observation: warnObservation(),
      photoBase64: 'photo-b64',
    );

    expect(harness.controller.phase, KioskPhase.validating);
    expect(harness.controller.awaitingOverride, isTrue);
    expect(harness.crm.putCalls, 0);

    await harness.controller.overrideAndSubmit();

    expect(harness.controller.phase, KioskPhase.success);
    expect(harness.crm.putCalls, 1);
    expect(harness.recorder.records.last.overridden, isTrue);
  });

  test('check-out mengirim status out dan mempertahankan foto lama', () async {
    final harness = Harness(detail: checkedInVisitor());
    await harness.controller.scan('V-1');
    await harness.controller.requestCheckout();

    expect(harness.controller.phase, KioskPhase.success);
    final update = harness.crm.updates.single;
    expect(update.status, 'out');
    expect(update.photoData, 'old-photo');
    expect(update.checkinAt, '2026-01-01T09:00:00.000Z');
    expect(update.checkoutAt, endsWith('Z'));
    expect(harness.controller.lastAction, KioskAction.checkout);
  });

  test('shadow mode mencatat keputusan tetapi tetap melanjutkan', () async {
    final harness = Harness(detail: waitingVisitor(), shadowMode: true);
    await harness.controller.scan('V-1');
    harness.controller.requestCheckin();

    await harness.controller.submitCapture(
      observation: const FaceObservation(faceDetected: false),
      photoBase64: 'photo-b64',
    );

    expect(harness.controller.phase, KioskPhase.success);
    expect(harness.crm.putCalls, 1);
    expect(harness.recorder.records.last.wouldBlock, isTrue);
  });

  test('kegagalan submit menghasilkan error', () async {
    final harness = Harness(
      detail: waitingVisitor(),
      putError: CrmException(
        kind: CrmErrorKind.connection,
        message: 'down',
      ),
    );
    await harness.controller.scan('V-1');
    harness.controller.requestCheckin();

    await harness.controller.submitCapture(
      observation: passObservation(),
      photoBase64: 'photo-b64',
    );

    expect(harness.controller.phase, KioskPhase.error);
    expect(harness.controller.errorMessage, contains('Failed Connect'));
  });

  test('kegagalan capture menghasilkan error', () async {
    final harness = Harness(detail: waitingVisitor());
    await harness.controller.scan('V-1');
    harness.controller.requestCheckin();

    harness.controller.reportCaptureError('Kamera mati');

    expect(harness.controller.phase, KioskPhase.error);
    expect(harness.controller.errorMessage, contains('Kamera mati'));
  });

  test('reset mengembalikan ke idle dan membersihkan data', () async {
    final harness = Harness(detail: waitingVisitor());
    await harness.controller.scan('V-1');
    harness.controller.reset();

    expect(harness.controller.phase, KioskPhase.idle);
    expect(harness.controller.visitor, isNull);
    expect(harness.controller.gateResult, isNull);
  });
}
