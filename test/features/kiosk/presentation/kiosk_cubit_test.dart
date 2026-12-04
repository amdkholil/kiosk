import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/clock/clock.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/logging/redacting_logger.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/face_visibility.dart';
import 'package:rebuild_flutter/features/face/domain/multi_frame_gate.dart';
import 'package:rebuild_flutter/features/face/domain/shadow_mode_recorder.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/crm_client.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_action.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_state_machine.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/kiosk_cubit.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/kiosk_state.dart';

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
    cubit = KioskCubit(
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
  late final KioskCubit cubit;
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
  late Harness harness;

  blocTest<KioskCubit, KioskState>(
    'scan waiting menghasilkan checkinReady',
    build: () => (harness = Harness(detail: waitingVisitor())).cubit,
    act: (cubit) => cubit.scan('V-1'),
    expect: () => <Matcher>[
      isA<KioskState>().having((s) => s.phase, 'phase', KioskPhase.verifying),
      isA<KioskState>()
          .having((s) => s.phase, 'phase', KioskPhase.checkinReady)
          .having((s) => s.visitor?.name, 'visitor', 'Budi'),
    ],
    verify: (_) => expect(harness.crm.getCalls, 1),
  );

  blocTest<KioskCubit, KioskState>(
    'scan in menghasilkan checkoutReady',
    build: () => (harness = Harness(detail: checkedInVisitor())).cubit,
    act: (cubit) => cubit.scan('V-1'),
    verify: (cubit) => expect(cubit.phase, KioskPhase.checkoutReady),
  );

  blocTest<KioskCubit, KioskState>(
    'scan out menghasilkan denied',
    build: () => (harness = Harness(detail: checkedOutVisitor())).cubit,
    act: (cubit) => cubit.scan('V-1'),
    verify: (cubit) => expect(cubit.phase, KioskPhase.denied),
  );

  blocTest<KioskCubit, KioskState>(
    'rejection visitor out menampilkan denied dengan data visitor',
    build: () => (harness = Harness(
      detail: checkedOutVisitor(),
      getError: CrmException(
        kind: CrmErrorKind.visitorRejected,
        message: 'Your status is out',
        statusCode: 400,
        visitor: checkedOutVisitor(),
        serverStatus: 'Your status is out',
      ),
    )).cubit,
    act: (cubit) => cubit.scan('V-1'),
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.denied);
      expect(cubit.visitor?.status, VisitStatus.checkedOut);
      expect(cubit.errorMessage, isNull);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'rejection visitor belum divalidasi menampilkan denied',
    build: () => (harness = Harness(
      detail: waitingVisitor(),
      getError: CrmException(
        kind: CrmErrorKind.visitorRejected,
        message: 'Not Validation',
        statusCode: 400,
        visitor: waitingVisitor(),
        serverStatus: 'Not Validation',
      ),
    )).cubit,
    act: (cubit) => cubit.scan('V-1'),
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.denied);
      expect(cubit.visitor?.status, VisitStatus.waiting);
      expect(cubit.errorMessage, isNull);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'kode visitor tidak ditemukan menghasilkan error spesifik',
    build: () => (harness = Harness(
      detail: waitingVisitor(),
      getError: CrmException(
        kind: CrmErrorKind.visitorNotFound,
        message: 'Kode visitor tidak ditemukan',
        statusCode: 400,
      ),
    )).cubit,
    act: (cubit) => cubit.scan('V-1'),
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, contains('tidak ditemukan'));
    },
  );

  blocTest<KioskCubit, KioskState>(
    'autentikasi gagal menghasilkan error spesifik',
    build: () => (harness = Harness(
      detail: waitingVisitor(),
      getError: CrmException(
        kind: CrmErrorKind.notAuthenticated,
        message: 'Autentikasi perangkat gagal',
        statusCode: 400,
      ),
    )).cubit,
    act: (cubit) => cubit.scan('V-1'),
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, contains('Autentikasi'));
    },
  );

  blocTest<KioskCubit, KioskState>(
    'HTTP 400 generik memakai pesan 1004',
    build: () => (harness = Harness(
      detail: waitingVisitor(),
      getError: CrmException(
        kind: CrmErrorKind.http,
        message: 'rejected',
        statusCode: 400,
      ),
    )).cubit,
    act: (cubit) => cubit.scan('V-1'),
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, 'Permintaan ditolak server [1004] !');
    },
  );

  blocTest<KioskCubit, KioskState>(
    'kegagalan verifikasi menghasilkan error',
    build: () => (harness = Harness(
      detail: waitingVisitor(),
      getError: CrmException(kind: CrmErrorKind.connection, message: 'down'),
    )).cubit,
    act: (cubit) => cubit.scan('V-1'),
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, contains('Failed Connect'));
    },
  );

  blocTest<KioskCubit, KioskState>(
    'check-in lulus mengirim status in dan foto',
    build: () => (harness = Harness(detail: waitingVisitor())).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckin();
      expect(cubit.phase, KioskPhase.capturing);

      await cubit.submitCapture(
        observation: passObservation(),
        photoBase64: 'photo-b64',
      );
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.success);
      expect(harness.crm.updates, hasLength(1));
      final update = harness.crm.updates.single;
      expect(update.status, 'in');
      expect(update.photoData, 'photo-b64');
      expect(update.checkinAt, endsWith('Z'));
      expect(update.checkoutAt, '');
    },
  );

  blocTest<KioskCubit, KioskState>(
    'gate gagal tidak mengirim foto ke CRM',
    build: () => (harness = Harness(detail: waitingVisitor())).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckin();

      await cubit.submitCapture(
        observation: const FaceObservation(faceDetected: false),
        photoBase64: 'photo-b64',
      );
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.checkinReady);
      expect(cubit.gateResult?.decision, GateDecision.fail);
      expect(cubit.awaitingOverride, isFalse);
      expect(harness.crm.putCalls, 0);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'hasil ambigu memerlukan override sebelum submit',
    build: () => (harness = Harness(detail: waitingVisitor())).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckin();
      await cubit.submitCapture(
        observation: warnObservation(),
        photoBase64: 'photo-b64',
      );

      expect(cubit.phase, KioskPhase.validating);
      expect(cubit.awaitingOverride, isTrue);
      expect(harness.crm.putCalls, 0);

      await cubit.overrideAndSubmit();
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.success);
      expect(harness.crm.putCalls, 1);
      expect(harness.recorder.records.last.overridden, isTrue);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'check-out memicu capture dan mengirim foto baru',
    build: () => (harness = Harness(detail: checkedInVisitor())).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckout();
      expect(cubit.phase, KioskPhase.checkoutCapturing);
      expect(harness.crm.putCalls, 0);
      await cubit.submitCapture(
        observation: passObservation(),
        photoBase64: 'new-photo',
      );
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.success);
      final update = harness.crm.updates.single;
      expect(update.status, 'out');
      expect(update.photoData, 'new-photo');
      expect(update.checkinAt, '2026-01-01T09:00:00.000Z');
      expect(update.checkoutAt, endsWith('Z'));
      expect(cubit.lastAction, KioskAction.checkout);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'check-out ditolak restricted area menampilkan pesan khusus',
    build: () => (harness = Harness(
      detail: checkedInVisitor(),
      putError: CrmException(
        kind: CrmErrorKind.restrictedAreaActive,
        message: 'Visitor still has active restricted area.',
        statusCode: 409,
      ),
    )).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckout();
      await cubit.submitCapture(
        observation: passObservation(),
        photoBase64: 'new-photo',
      );
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, contains('restricted area'));
      expect(cubit.lastAction, KioskAction.checkout);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'gate check-out gagal kembali ke checkoutReady tanpa mengirim status',
    build: () => (harness = Harness(detail: checkedInVisitor())).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckout();
      await cubit.submitCapture(
        observation: const FaceObservation(faceDetected: false),
        photoBase64: 'new-photo',
      );
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.checkoutReady);
      expect(harness.crm.putCalls, 0);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'peringatan check-out dapat di-override dengan foto baru',
    build: () => (harness = Harness(detail: checkedInVisitor())).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckout();
      await cubit.submitCapture(
        observation: warnObservation(),
        photoBase64: 'new-photo',
      );
      expect(cubit.phase, KioskPhase.checkoutValidating);
      expect(cubit.awaitingOverride, isTrue);
      expect(harness.crm.putCalls, 0);
      await cubit.overrideAndSubmit();
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.success);
      expect(harness.crm.updates.single.photoData, 'new-photo');
      expect(harness.recorder.records.last.overridden, isTrue);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'shadow mode mencatat keputusan tetapi tetap melanjutkan',
    build: () =>
        (harness = Harness(detail: waitingVisitor(), shadowMode: true)).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckin();
      await cubit.submitCapture(
        observation: const FaceObservation(faceDetected: false),
        photoBase64: 'photo-b64',
      );
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.success);
      expect(harness.crm.putCalls, 1);
      expect(harness.recorder.records.last.wouldBlock, isTrue);
    },
  );

  blocTest<KioskCubit, KioskState>(
    'kegagalan submit menghasilkan error',
    build: () => (harness = Harness(
      detail: waitingVisitor(),
      putError: CrmException(kind: CrmErrorKind.connection, message: 'down'),
    )).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckin();
      await cubit.submitCapture(
        observation: passObservation(),
        photoBase64: 'photo-b64',
      );
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, contains('Failed Connect'));
    },
  );

  blocTest<KioskCubit, KioskState>(
    'kegagalan capture menghasilkan error',
    build: () => (harness = Harness(detail: waitingVisitor())).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.requestCheckin();
      cubit.reportCaptureError('Kamera mati');
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, contains('Kamera mati'));
    },
  );

  blocTest<KioskCubit, KioskState>(
    'reset mengembalikan ke idle dan membersihkan data',
    build: () => (harness = Harness(detail: waitingVisitor())).cubit,
    act: (cubit) async {
      await cubit.scan('V-1');
      cubit.reset();
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.idle);
      expect(cubit.visitor, isNull);
      expect(cubit.gateResult, isNull);
    },
  );
  blocTest<KioskCubit, KioskState>(
    'HTTP 404/410 menghasilkan Data Not Found, 401 tetap error generik',
    build: () {
      harness = Harness(detail: waitingVisitor());
      return harness.cubit;
    },
    act: (cubit) async {
      harness.crm.getError = CrmException(
        kind: CrmErrorKind.http,
        message: 'not found',
        statusCode: 404,
      );
      await cubit.scan('V-1');
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, 'Data Not Found !');
    },
  );

  blocTest<KioskCubit, KioskState>(
    'HTTP 401 tetap error generik',
    build: () {
      harness = Harness(detail: waitingVisitor());
      return harness.cubit;
    },
    act: (cubit) async {
      harness.crm.getError = CrmException(
        kind: CrmErrorKind.http,
        message: 'unauthorized',
        statusCode: 401,
      );
      await cubit.scan('V-1');
    },
    verify: (cubit) {
      expect(cubit.phase, KioskPhase.error);
      expect(cubit.errorMessage, 'Failed to Get Data From Server [1002] !');
    },
  );
}
