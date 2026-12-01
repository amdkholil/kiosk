import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/clock/clock.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/logging/redacting_logger.dart';
import 'package:rebuild_flutter/data/crm/crm_client.dart';
import 'package:rebuild_flutter/domain/checkin/kiosk_controller.dart';
import 'package:rebuild_flutter/domain/checkin/visitor.dart';
import 'package:rebuild_flutter/domain/face/face_observation.dart';
import 'package:rebuild_flutter/domain/face/face_visibility.dart';
import 'package:rebuild_flutter/domain/face/multi_frame_gate.dart';
import 'package:rebuild_flutter/domain/face/shadow_mode_recorder.dart';
import 'package:rebuild_flutter/ui/kiosk_shell.dart';
import 'package:rebuild_flutter/ui/screens/idle_screen.dart';
import 'package:rebuild_flutter/ui/screens/validating_screen.dart';
import 'package:rebuild_flutter/ui/screens/verify_screen.dart';

class _FakeCrm implements CrmClient {
  final List<StatusUpdate> updates = <StatusUpdate>[];

  @override
  Future<VisitorDetail> getVisitorDetail(
    String code, {
    CancellationToken? cancelToken,
  }) async {
    return VisitorDetail.fromJson(<String, dynamic>{
      'nomorvisit': 'V-1',
      'status': 'waiting',
      'levelone_validation': true,
      'company': 'DTP',
      'name': 'Budi',
      'visitfordescription': 'Meeting',
    });
  }

  @override
  Future<void> updateStatus(
    StatusUpdate update, {
    CancellationToken? cancelToken,
  }) async {
    updates.add(update);
  }
}

class _ConfigurableCrm implements CrmClient {
  _ConfigurableCrm({this.detail, this.error});

  final VisitorDetail? detail;
  final CrmException? error;

  @override
  Future<VisitorDetail> getVisitorDetail(
    String code, {
    CancellationToken? cancelToken,
  }) async {
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return detail!;
  }

  @override
  Future<void> updateStatus(
    StatusUpdate update, {
    CancellationToken? cancelToken,
  }) async {}
}

KioskController buildController({
  bool autoReturn = false,
  CrmClient? crm,
  bool manualEntryEnabled = true,
  bool manualEntryVisible = false,
}) {
  return KioskController(
    config: AppConfig.fromJson(<String, dynamic>{
      'version': 1,
      'crm_base_url': 'https://crm.example.com/',
      'username': 'device',
      'password': 'secret',
      'idle_timeout_ms': 50,
      'min_validation_frames': 1,
      'manual_entry_enabled': manualEntryEnabled,
      'manual_entry_visible': manualEntryVisible,
    }),
    crmClient: crm ?? _FakeCrm(),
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
    shadowRecorder: ShadowModeRecorder(logger: RedactingLogger()),
    autoReturnEnabled: autoReturn,
  );
}

const passObservation = FaceObservation(
  faceDetected: true,
  detectionConfidence: 0.9,
  faceSizeRatio: 0.2,
  leftEye: NormalizedPoint(0.35, 0.4),
  rightEye: NormalizedPoint(0.6, 0.4),
  leftEyeContrast: 0.5,
  rightEyeContrast: 0.5,
  lowerFaceVisibility: 0.9,
);

const warnObservation = FaceObservation(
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
  testWidgets('layar idle tampil saat awal', (tester) async {
    final controller = buildController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );

    expect(find.byType(IdleScreen), findsOneWidget);
    expect(find.byKey(const Key('home-prompt')), findsOneWidget);
  });

  testWidgets('input kode manual memulai verifikasi', (tester) async {
    final controller = buildController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await tester.enterText(find.byKey(const Key('hidden-code-input')), 'V-1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump();

    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('input manual disembunyikan saat config produksi', (
    tester,
  ) async {
    final controller = buildController(manualEntryEnabled: false);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );

    expect(find.byKey(const Key('hidden-code-input')), findsNothing);
    expect(find.byKey(const Key('visible-code-input')), findsNothing);
  });

  testWidgets('input terlihat tampil dan hidden input tidak dipasang', (
    tester,
  ) async {
    final controller = buildController(manualEntryVisible: true);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await tester.pump();

    expect(find.byKey(const Key('visible-code-input')), findsOneWidget);
    expect(find.byKey(const Key('hidden-code-input')), findsNothing);
    final field = tester.widget<TextField>(
      find.byKey(const Key('visible-code-input')),
    );
    expect(field.focusNode?.hasFocus, isTrue);
  });

  testWidgets('input terlihat mengirim kode lewat Enter', (tester) async {
    final controller = buildController(manualEntryVisible: true);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await tester.pump();
    await tester.enterText(find.byKey(const Key('visible-code-input')), 'V-1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump();

    expect(find.text('Budi'), findsOneWidget);
    expect(find.byKey(const Key('visible-code-input')), findsNothing);
  });

  testWidgets('input terlihat mengirim kode lewat tombol', (tester) async {
    final controller = buildController(manualEntryVisible: true);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await tester.pump();
    await tester.enterText(find.byKey(const Key('visible-code-input')), 'V-1');
    await tester.tap(find.byKey(const Key('visible-code-submit')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('input terlihat mengabaikan kode kosong', (tester) async {
    final controller = buildController(manualEntryVisible: true);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await tester.pump();
    await tester.enterText(find.byKey(const Key('visible-code-input')), '   ');
    await tester.tap(find.byKey(const Key('visible-code-submit')));
    await tester.pump();
    await tester.pump();

    expect(find.byType(IdleScreen), findsOneWidget);
    expect(find.text('Budi'), findsNothing);
    final field = tester.widget<TextField>(
      find.byKey(const Key('visible-code-input')),
    );
    expect(field.focusNode?.hasFocus, isTrue);
  });

  testWidgets('check-in memicu capture otomatis sekali', (tester) async {
    var captures = 0;
    final controller = buildController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(
          controller: controller,
          onCaptureRequested: () {
            captures++;
          },
        ),
      ),
    );
    await controller.scan('V-1');
    await tester.pump();
    await tester.tap(find.byKey(const Key('primary-action')));
    await tester.pump();

    expect(captures, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(captures, 1);
  });

  testWidgets('scan menampilkan data pengunjung dan tombol Check In', (
    tester,
  ) async {
    final controller = buildController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await controller.scan('V-1');
    await tester.pump();

    expect(find.byType(VerifyScreen), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Check In'), findsOneWidget);
  });

  testWidgets('alur check-in sukses menampilkan hasil', (tester) async {
    final controller = buildController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await controller.scan('V-1');
    await tester.pump();
    await tester.tap(find.byKey(const Key('primary-action')));
    await tester.pump();

    await controller.submitCapture(
      observation: passObservation,
      photoBase64: 'photo',
    );
    await tester.pump();

    expect(find.byKey(const Key('success-message')), findsOneWidget);
    expect(find.textContaining('Success'), findsOneWidget);
  });

  testWidgets('hasil ambigu menampilkan retry dan override', (tester) async {
    final controller = buildController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await controller.scan('V-1');
    await tester.pump();
    await tester.tap(find.byKey(const Key('primary-action')));
    await tester.pump();
    await controller.submitCapture(
      observation: warnObservation,
      photoBase64: 'photo',
    );
    await tester.pump();

    expect(find.text('Please check your photo'), findsOneWidget);
    expect(find.byKey(const Key('retry-button')), findsOneWidget);
    expect(find.byKey(const Key('override-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('override-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const Key('success-message')), findsOneWidget);
  });

  testWidgets('auto-return membawa kembali ke idle', (tester) async {
    final controller = buildController(autoReturn: true);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await controller.scan('V-1');
    await tester.pump();
    await tester.tap(find.byKey(const Key('primary-action')));
    await tester.pump();
    await controller.submitCapture(
      observation: passObservation,
      photoBase64: 'photo',
    );
    await tester.pump();
    expect(find.byKey(const Key('success-message')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();

    expect(find.byType(IdleScreen), findsOneWidget);
  });

  testWidgets('pengunjung sudah keluar menampilkan akses ditolak', (
    tester,
  ) async {
    final controller = buildController(
      crm: _ConfigurableCrm(
        detail: VisitorDetail.fromJson(<String, dynamic>{
          'nomorvisit': 'V-1',
          'status': 'out',
          'levelone_validation': true,
        }),
      ),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await controller.scan('V-1');
    await tester.pump();

    expect(find.byKey(const Key('denied-title')), findsOneWidget);
    expect(find.text('Access Denied'), findsOneWidget);
  });

  testWidgets('error koneksi menampilkan pesan gagal', (tester) async {
    final controller = buildController(
      crm: _ConfigurableCrm(
        error: CrmException(kind: CrmErrorKind.connection, message: 'down'),
      ),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: KioskShell(controller: controller)),
    );
    await controller.scan('V-1');
    await tester.pump();

    expect(find.byKey(const Key('error-message')), findsOneWidget);
    expect(find.textContaining('Failed Connect'), findsOneWidget);
  });

  testWidgets('ValidatingScreen menampilkan umpan balik', (tester) async {
    const result = FaceVisibilityResult(
      decision: GateDecision.fail,
      criteria: <FaceCriterion, CriterionResult>{
        FaceCriterion.lowerFace: CriterionResult(
          criterion: FaceCriterion.lowerFace,
          state: CriterionState.fail,
          score: 0,
          message: 'Lepas masker atau penutup hidung dan mulut.',
        ),
      },
      feedback: <String>['Lepas masker atau penutup hidung dan mulut.'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: VerifyScreen(
          visitor: VisitorDetail.fromJson(<String, dynamic>{
            'nomorvisit': 'V-1',
            'status': 'waiting',
            'levelone_validation': true,
            'company': 'DTP',
            'name': 'Budi',
            'visitfordescription': 'Meeting',
          }),
          actionLabel: 'Check In',
          onAction: () {},
          hideAction: true,
          overlay: ValidationOverlay(result: result, onRetry: () {}),
        ),
      ),
    );

    expect(find.text('Photo does not meet requirements'), findsOneWidget);
    expect(
      find.text('Lepas masker atau penutup hidung dan mulut.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('override-button')), findsNothing);
  });
}
