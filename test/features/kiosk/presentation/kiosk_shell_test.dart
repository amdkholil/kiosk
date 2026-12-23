import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/clock/clock.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/config_store.dart';
import 'package:rebuild_flutter/core/logging/redacting_logger.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_frame.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_service.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/crm_client.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_state_machine.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/kiosk_cubit.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/face_visibility.dart';
import 'package:rebuild_flutter/features/face/domain/multi_frame_gate.dart';
import 'package:rebuild_flutter/features/face/domain/shadow_mode_recorder.dart';
import 'package:rebuild_flutter/core/config/welcome_media_item.dart';
import 'package:rebuild_flutter/core/ui/theme/kiosk_theme.dart';
import 'package:rebuild_flutter/core/ui/widgets/kiosk_button.dart';
import 'package:rebuild_flutter/features/media/domain/kiosk_player.dart';
import 'package:rebuild_flutter/features/media/presentation/media_cubit.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/config/config_page.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/kiosk_shell.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/idle/idle_screen.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/modals/validating_screen.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/verify/verify_screen.dart';

class _NotReadyCamera implements CameraService {
  final ChangeNotifier _notifier = ChangeNotifier();

  @override
  Listenable get listenable => _notifier;

  @override
  bool get isReady => false;

  @override
  bool get isPreviewing => false;

  @override
  String? get errorMessage => null;

  @override
  Future<void> activatePreview() async {}

  @override
  Future<void> deactivatePreview() async {}

  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {
    _notifier.dispose();
  }

  @override
  CameraLiveFrame? latestFrame() => null;

  @override
  Widget buildPreview() => const SizedBox.shrink();

  @override
  Future<CameraCapture> capture({bool includeGray = true}) async {
    throw UnimplementedError();
  }
}

class _NoopPlayer implements KioskPlayer {
  @override
  Object? get videoSurface => null;

  @override
  Future<void> open(String uri, {bool play = true}) async {}

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> waitUntilCompleted({Future<void>? cancel}) async {}

  @override
  Future<void> dispose() async {}
}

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

class _PendingCrm implements CrmClient {
  final Completer<VisitorDetail> completer = Completer<VisitorDetail>();

  @override
  Future<VisitorDetail> getVisitorDetail(
    String code, {
    CancellationToken? cancelToken,
  }) => completer.future;

  @override
  Future<void> updateStatus(
    StatusUpdate update, {
    CancellationToken? cancelToken,
  }) async {}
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

class _FakeConfigStore implements ConfigStore {
  @override
  String get writePath => '/tmp/kiosk_config.json';

  @override
  Map<String, dynamic> loadMap() => <String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://crm.example.com/',
  };

  @override
  AppConfig load() => AppConfig.fromJson(loadMap());

  @override
  Future<void> save(Map<String, dynamic> patch) async {}
}

KioskCubit buildController({
  bool autoReturn = false,
  CrmClient? crm,
  bool manualEntryEnabled = true,
  bool manualEntryVisible = false,
}) {
  return KioskCubit(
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
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));

    expect(find.byType(IdleScreen), findsOneWidget);
    expect(find.byKey(const Key('home-prompt')), findsOneWidget);
  });

  testWidgets('input kode manual memulai verifikasi', (tester) async {
    final controller = buildController();
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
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
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));

    expect(find.byKey(const Key('hidden-code-input')), findsNothing);
    expect(find.byKey(const Key('visible-code-input')), findsNothing);
  });

  testWidgets('input terlihat tampil dan hidden input tidak dipasang', (
    tester,
  ) async {
    final controller = buildController(manualEntryVisible: true);
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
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
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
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
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('visible-code-input')), 'V-1');
    await tester.tap(find.byKey(const Key('visible-code-submit')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('input terlihat mengabaikan kode kosong', (tester) async {
    final controller = buildController(manualEntryVisible: true);
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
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
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(
          cubit: controller,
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

  testWidgets('check-out langsung selesai tanpa capture', (tester) async {
    final detail = VisitorDetail.fromJson(<String, dynamic>{
      'nomorvisit': 'V-1',
      'status': 'in',
      'levelone_validation': true,
      'company': 'DTP',
      'name': 'Budi',
      'visitfordescription': 'Meeting',
    });
    final controller = buildController(crm: _ConfigurableCrm(detail: detail));
    addTearDown(controller.close);
    var captures = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(
          cubit: controller,
          onCaptureRequested: () => captures++,
        ),
      ),
    );
    await controller.scan('V-1');
    await tester.pump();
    expect(find.text('Check Out'), findsOneWidget);

    await tester.tap(find.byKey(const Key('primary-action')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(controller.phase, KioskPhase.success);
    expect(captures, 0);
    expect(find.text('CHECK-OUT COMPLETE'), findsOneWidget);
  });

  testWidgets('scan menampilkan data pengunjung dan tombol Check In', (
    tester,
  ) async {
    final controller = buildController();
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
    await controller.scan('V-1');
    await tester.pump();

    expect(find.byType(VerifyScreen), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Check In'), findsOneWidget);
  });

  testWidgets('Check In tampil nonaktif dan Cancel tersedia saat kamera belum siap', (
    tester,
  ) async {
    final controller = buildController();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(
          cubit: controller,
          cameraService: _NotReadyCamera(),
        ),
      ),
    );
    await controller.scan('V-1');
    await tester.pump();

    final action = tester.widget<KioskButton>(
      find.byKey(const Key('primary-action')),
    );
    expect(action.onPressed, isNull);
    expect(find.text('Check In'), findsOneWidget);
    expect(find.byKey(const Key('cancel-action')), findsOneWidget);
  });

  testWidgets('alur check-in sukses menampilkan hasil', (tester) async {
    final controller = buildController();
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
    await controller.scan('V-1');
    await tester.pump();
    await tester.tap(find.byKey(const Key('primary-action')));
    await tester.pump();

    await controller.submitCapture(
      observation: passObservation,
      photoBase64: 'photo',
    );
    await tester.pump();

    expect(find.text('CHECK-IN COMPLETE'), findsOneWidget);
    expect(find.textContaining('Welcome, Budi'), findsOneWidget);
  });

  testWidgets('hasil ambigu menampilkan retry dan override', (tester) async {
    final controller = buildController();
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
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

    expect(find.text('CHECK-IN COMPLETE'), findsOneWidget);
  });

  testWidgets('auto-return membawa kembali ke idle', (tester) async {
    final controller = buildController(autoReturn: true);
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
    await controller.scan('V-1');
    await tester.pump();
    await tester.tap(find.byKey(const Key('primary-action')));
    await tester.pump();
    await controller.submitCapture(
      observation: passObservation,
      photoBase64: 'photo',
    );
    await tester.pump();
    expect(find.text('CHECK-IN COMPLETE'), findsOneWidget);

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
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
    await controller.scan('V-1');
    await tester.pump();

    expect(find.text('ACCESS DENIED'), findsOneWidget);
    expect(find.text('ACCESS DENIED'), findsOneWidget);
  });

  testWidgets('error koneksi menampilkan pesan gagal', (tester) async {
    final controller = buildController(
      crm: _ConfigurableCrm(
        error: CrmException(kind: CrmErrorKind.connection, message: 'down'),
      ),
    );
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
    await controller.scan('V-1');
    await tester.pump();

    expect(find.text('SYSTEM ERROR'), findsOneWidget);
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
  testWidgets('modal tampil di atas layar dasar', (tester) async {
    final crm = _PendingCrm();
    final controller = buildController(crm: crm);
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));

    final pending = controller.scan('V-1');
    await tester.pump();
    expect(find.byType(IdleScreen), findsOneWidget);
    expect(find.text('Verifying your pass'), findsOneWidget);

    crm.completer.complete(
      VisitorDetail.fromJson(<String, dynamic>{
        'nomorvisit': 'V-1',
        'status': 'waiting',
        'levelone_validation': true,
        'company': 'DTP',
        'name': 'Budi',
        'visitfordescription': 'Meeting',
      }),
    );
    await pending;
    await tester.pump();
    expect(find.byType(VerifyScreen), findsOneWidget);
    expect(find.text('Verifying your pass'), findsNothing);
  });

  testWidgets('scrim menyerap tap dan area close tetap berfungsi', (
    tester,
  ) async {
    var closeTaps = 0;
    final controller = buildController(
      crm: _ConfigurableCrm(
        detail: VisitorDetail.fromJson(<String, dynamic>{
          'nomorvisit': 'V-1',
          'status': 'out',
          'levelone_validation': true,
        }),
      ),
    );
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(cubit: controller, onClose: () => closeTaps++),
      ),
    );
    await controller.scan('V-1');
    await tester.pump();
    expect(find.text('ACCESS DENIED'), findsOneWidget);

    await tester.tapAt(const Offset(4, 4));
    await tester.pump();
    expect(find.text('ACCESS DENIED'), findsOneWidget);

    await tester.tap(find.byKey(const Key('kiosk-close')));
    expect(closeTaps, 1);
  });

  testWidgets('media sambutan mengatur dot dan judul idle', (tester) async {
    final controller = buildController();
    addTearDown(controller.close);
    final media = MediaCubit(
      items: const <WelcomeMediaItem>[
        WelcomeMediaItem(source: 'assets/video/a.mp4', title: 'Slide A'),
        WelcomeMediaItem(source: 'assets/video/b.mp4', title: 'Slide B'),
      ],
      player: _NoopPlayer(),
    );
    addTearDown(media.close);

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(cubit: controller, media: media),
      ),
    );
    await tester.pump();

    expect(find.text('Slide A'), findsOneWidget);
    expect(find.byKey(const Key('home-slide-dots')), findsOneWidget);
    expect(find.byKey(const Key('home-slide-dot-1')), findsOneWidget);
  });

  testWidgets('media image carousel tampil sebagai image', (tester) async {
    final controller = buildController();
    addTearDown(controller.close);
    final media = MediaCubit(
      items: const <WelcomeMediaItem>[
        WelcomeMediaItem(
          source: '/tmp/carousel-image.png',
          title: 'Image Slide',
          kind: MediaKind.image,
        ),
      ],
      player: _NoopPlayer(),
    );
    addTearDown(media.close);

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(cubit: controller, media: media),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('home-carousel-image')), findsOneWidget);
    expect(find.text('Image Slide'), findsOneWidget);
  });

  testWidgets('Cancel di verifikasi kembali ke idle dan membersihkan data', (
    tester,
  ) async {
    final controller = buildController();
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(home: KioskShell(cubit: controller)));
    await controller.scan('V-1');
    await tester.pump();
    expect(find.byType(VerifyScreen), findsOneWidget);
    expect(controller.visitor, isNotNull);

    await tester.tap(find.byKey(const Key('cancel-action')));
    await tester.pump();

    expect(find.byType(IdleScreen), findsOneWidget);
    expect(find.byType(VerifyScreen), findsNothing);
    expect(controller.visitor, isNull);
    expect(controller.phase, KioskPhase.idle);
  });
  testWidgets('tap jam 10x membuka halaman config penuh', (tester) async {
    final controller = buildController();
    addTearDown(controller.close);
    var opened = 0;
    var closed = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(
          cubit: controller,
          configStore: _FakeConfigStore(),
          onOpenConfig: () => opened++,
          onCloseConfig: () async {
            closed++;
          },
        ),
      ),
    );
    await tester.pump();

    for (var index = 0; index < 10; index++) {
      await tester.tap(find.byKey(const Key('secret-tap-detector')));
    }
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(find.byKey(const Key('config-crm_base_url')), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);

    await tester.tap(find.text('Kembali'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(closed, 1);
  });
  testWidgets('halaman config mengikuti tema aktif saat dibuka', (tester) async {
    final controller = buildController();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MaterialApp(
        home: KioskTheme(
          mode: KioskBrightness.light,
          child: KioskShell(
            cubit: controller,
            configStore: _FakeConfigStore(),
          ),
        ),
      ),
    );
    await tester.pump();

    for (var index = 0; index < 10; index++) {
      await tester.tap(find.byKey(const Key('secret-tap-detector')));
    }
    await tester.pumpAndSettle();

    final configContext = tester.element(find.byType(ConfigPage));
    expect(KioskTheme.modeOf(configContext), KioskBrightness.light);
  });

  testWidgets('geser carousel mengubah index media', (tester) async {
    final controller = buildController();
    addTearDown(controller.close);
    final media = MediaCubit(
      items: const <WelcomeMediaItem>[
        WelcomeMediaItem(source: '/tmp/a.png', kind: MediaKind.image),
        WelcomeMediaItem(source: '/tmp/b.png', kind: MediaKind.image),
      ],
      player: _NoopPlayer(),
    );
    addTearDown(media.close);

    await tester.pumpWidget(
      MaterialApp(
        home: KioskShell(cubit: controller, media: media),
      ),
    );
    await tester.pump();

    final center = tester.getCenter(find.byKey(const Key('home-video')));
    final gesture = await tester.startGesture(center);
    for (var step = 0; step < 10; step++) {
      await gesture.moveBy(const Offset(-12, 0));
      await tester.pump();
    }
    await gesture.up();
    await tester.pump();

    expect(media.state.index, 1);
  });
}
