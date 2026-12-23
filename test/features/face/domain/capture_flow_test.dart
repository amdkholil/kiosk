import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/clock/clock.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/logging/redacting_logger.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/crm_client.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_frame.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/kiosk_cubit.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_state_machine.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/face/domain/face_landmark_detector.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/face_visibility.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';
import 'package:rebuild_flutter/features/face/domain/lower_face_classifier.dart';
import 'package:rebuild_flutter/features/face/domain/multi_frame_gate.dart';
import 'package:rebuild_flutter/features/face/domain/shadow_mode_recorder.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_service.dart';
import 'package:rebuild_flutter/features/face/domain/capture_flow.dart';

AppConfig config() {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://crm.example.com/',
    'username': 'device',
    'password': 'secret',
    'idle_timeout_ms': 1000,
    'min_validation_frames': 1,
  });
}

class FakeCrm implements CrmClient {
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

class FakeCameraService implements CameraService {
  FakeCameraService({this.photoBytes});

  final Uint8List? photoBytes;
  final ChangeNotifier _notifier = ChangeNotifier();

  @override
  Listenable get listenable => _notifier;

  @override
  bool get isReady => true;

  @override
  bool get isPreviewing => true;

  @override
  Future<void> activatePreview() async {}

  @override
  Future<void> deactivatePreview() async {}

  @override
  String? get errorMessage => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {}

  @override
  CameraLiveFrame? latestFrame() => null;

  @override
  Widget buildPreview() => const SizedBox();

  @override
  Future<CameraCapture> capture({bool includeGray = true}) async {
    return CameraCapture(
      photo: CapturedPhoto(
        bytes: photoBytes ?? Uint8List.fromList(<int>[1, 2, 3]),
        mimeType: 'image/jpeg',
      ),
      gray: GrayImage.filled(width: 2, height: 2, value: 128),
      capturedAt: DateTime.utc(2026, 1, 1, 10),
    );
  }
}

class PassingDetector implements FaceLandmarkDetector {
  @override
  Future<FaceObservation> detect(GrayImage image) async {
    return const FaceObservation(
      faceDetected: true,
      detectionConfidence: 0.9,
      faceSizeRatio: 0.2,
      leftEye: NormalizedPoint(0.35, 0.4),
      rightEye: NormalizedPoint(0.6, 0.4),
      leftEyeContrast: 0.5,
      rightEyeContrast: 0.5,
      lowerFaceVisibility: 0.9,
      box: NormalizedBox(left: 0.1, top: 0.1, right: 0.9, bottom: 0.9),
    );
  }
}

class FakeMaskClassifier implements LowerFaceClassifier {
  FakeMaskClassifier(this.label);

  final MaskLabel? label;

  @override
  Future<LowerFaceClassification> classifyRgb({
    required Uint8List rgb,
    required int width,
    required int height,
    required NormalizedBox box,
  }) async {
    return LowerFaceClassification(label: label, confidence: 0.9);
  }

  @override
  Future<void> dispose() async {}
}

class UnavailableDetector implements FaceLandmarkDetector {
  @override
  Future<FaceObservation> detect(GrayImage image) async {
    throw FaceDetectorUnavailableException('Model belum tersedia');
  }
}

KioskCubit buildController(FakeCrm crm) {
  return KioskCubit(
    config: config(),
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
    gate: MultiFrameGate(minSamples: 1),
    shadowRecorder: ShadowModeRecorder(logger: RedactingLogger()),
    autoReturnEnabled: false,
  );
}

void main() {
  test('capture flow mengirim foto dan status check-in', () async {
    final crm = FakeCrm();
    final controller = buildController(crm);
    addTearDown(controller.close);
    final flow = CaptureFlow(
      cubit: controller,
      camera: FakeCameraService(),
      detector: PassingDetector(),
    );

    await controller.scan('V-1');
    controller.requestCheckin();
    await flow.captureAndSubmit();

    expect(controller.phase, KioskPhase.success);
    expect(crm.updates, hasLength(1));
    expect(crm.updates.single.status, 'in');
    expect(crm.updates.single.photoData, 'AQID');
  });

  test('detector yang tidak tersedia menghasilkan error', () async {
    final crm = FakeCrm();
    final controller = buildController(crm);
    addTearDown(controller.close);
    final flow = CaptureFlow(
      cubit: controller,
      camera: FakeCameraService(),
      detector: UnavailableDetector(),
    );

    await controller.scan('V-1');
    controller.requestCheckin();
    await flow.captureAndSubmit();

    expect(controller.phase, KioskPhase.error);
    expect(controller.errorMessage, contains('Model belum tersedia'));
    expect(crm.updates, isEmpty);
  });

  test(
    'masker yang terdeteksi menjadi warning yang dapat di-override',
    () async {
      final crm = FakeCrm();
      final controller = buildController(crm);
      addTearDown(controller.close);
      final flow = CaptureFlow(
        cubit: controller,
        camera: FakeCameraService(
          photoBytes: Uint8List.fromList(
            img.encodeJpg(img.Image(width: 32, height: 32)),
          ),
        ),
        detector: PassingDetector(),
        maskClassifier: FakeMaskClassifier(MaskLabel.maskOn),
      );

      await controller.scan('V-1');
      controller.requestCheckin();
      await flow.captureAndSubmit();

      expect(controller.phase, KioskPhase.validating);
      expect(controller.gateResult?.decision, GateDecision.warn);
      expect(controller.awaitingOverride, isTrue);
      expect(crm.updates, isEmpty);

      await controller.overrideAndSubmit();
      expect(crm.updates, hasLength(1));
      expect(controller.phase, KioskPhase.success);
    },
  );

  test('no mask meloloskan gate dan mengirim foto', () async {
    final crm = FakeCrm();
    final controller = buildController(crm);
    addTearDown(controller.close);
    final flow = CaptureFlow(
      cubit: controller,
      camera: FakeCameraService(
        photoBytes: Uint8List.fromList(
          img.encodeJpg(img.Image(width: 32, height: 32)),
        ),
      ),
      detector: PassingDetector(),
      maskClassifier: FakeMaskClassifier(MaskLabel.noMask),
    );

    await controller.scan('V-1');
    controller.requestCheckin();
    await flow.captureAndSubmit();

    expect(controller.phase, KioskPhase.success);
    expect(crm.updates, hasLength(1));
    expect(crm.updates.single.status, 'in');
  });
}
