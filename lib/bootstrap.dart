import 'dart:async';
import 'dart:io' show Platform, exit;

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/clock/clock.dart';
import 'core/config/app_config.dart';
import 'core/logging/redacting_logger.dart';
import 'features/camera/data/demo_camera_service.dart';
import 'features/camera/data/uvc_camera_service.dart';
import 'features/camera/domain/camera_backend.dart';
import 'features/camera/domain/camera_service.dart';
import 'features/face/data/demo_face_detector.dart';
import 'features/face/data/tflite_face_detector.dart';
import 'features/face/data/tflite_lower_face_classifier.dart';
import 'features/face/domain/capture_flow.dart';
import 'features/face/domain/face_landmark_detector.dart';
import 'features/face/domain/face_monitor.dart';
import 'features/face/domain/face_visibility.dart';
import 'features/face/domain/lower_face_classifier.dart';
import 'features/face/domain/multi_frame_gate.dart';
import 'features/face/domain/shadow_mode_recorder.dart';
import 'features/kiosk/data/crm/crm_api.dart';
import 'features/kiosk/domain/qr_input_source.dart';
import 'features/kiosk/data/crm/dio_transport.dart';
import 'features/kiosk/presentation/kiosk_cubit.dart';
import 'features/media/data/carousel_repository.dart';
import 'features/media/data/kiosk_audio.dart';
import 'features/media/data/media_kit_player.dart';
import 'features/media/presentation/media_cubit.dart';

/// Composition root: merakit seluruh service kiosk dari [AppConfig].
///
/// Widget tree tidak membuat service sendiri; ia hanya menerima [KioskServices]
/// yang sudah siap dipakai.
class KioskServices {
  KioskServices(this.config) {
    final transport = DioTransport(connectTimeout: config.requestTimeout);
    final crmApi = CrmApi(config: config, transport: transport);
    final policy = FaceVisibilityPolicy(thresholds: config.thresholds);
    final gate = MultiFrameGate(
      window: config.validationWindow,
      passRatio: config.passRatio,
      minSamples: config.minValidationFrames,
    );
    final shadowRecorder = ShadowModeRecorder(
      logger: RedactingLogger(),
      enabled: config.shadowMode,
    );
    cubit = KioskCubit(
      config: config,
      crmClient: crmApi,
      timeSync: TimeSyncService(),
      policy: policy,
      gate: gate,
      shadowRecorder: shadowRecorder,
    );
    final backend = selectCameraBackend(
      isWindows: Platform.isWindows,
      isLinux: Platform.isLinux,
      forceDemo: const bool.fromEnvironment('KIOSK_DEMO'),
    );
    cameraService = switch (backend) {
      CameraBackend.demo => DemoCameraService(),
      CameraBackend.windows => UvcCameraService(config: config),
      CameraBackend.linux => UvcCameraService(config: config),
    };
    faceDetector = backend == CameraBackend.demo
        ? const DemoFaceDetector()
        : TfliteFaceDetector();
    maskClassifier = TfliteLowerFaceClassifier();
    captureFlow = CaptureFlow(
      cubit: cubit,
      camera: cameraService,
      detector: faceDetector,
      maskClassifier: maskClassifier,
    );
    faceMonitor = FaceMonitor(camera: cameraService, detector: faceDetector);
    audio = KioskAudio();
    media = MediaCubit(
      items: config.welcomeMedia,
      player: MediaKitPlayer(),
      repository: CarouselRepository(config: config, transport: transport),
    );
  }

  final AppConfig config;
  late final KioskCubit cubit;
  late final CameraService cameraService;
  late final FaceLandmarkDetector faceDetector;
  late final LowerFaceClassifier maskClassifier;
  late final CaptureFlow captureFlow;
  late final FaceMonitor faceMonitor;
  late final MediaCubit media;
  late final KioskAudio audio;
  SerialQrInputSource? _serialInput;
  StreamSubscription<String>? _serialSubscription;

  void start() {
    unawaited(media.start());
    unawaited(cameraService.initialize());
    _startSerialIfConfigured();
  }

  void _startSerialIfConfigured() {
    final port = config.scannerPort?.trim();
    if (port == null || port.isEmpty) {
      return;
    }
    final input = SerialQrInputSource(
      portName: port,
      baudRate: config.scannerBaudRate,
    );
    _serialInput = input;
    _serialSubscription = input.codes.listen(cubit.scan);
    unawaited(_startSerial(input));
  }

  Future<void> _startSerial(SerialQrInputSource input) async {
    try {
      await input.start();
    } catch (error) {
      debugPrint('Serial scanner tidak tersedia: $error');
    }
  }

  void capture() {
    unawaited(captureFlow.captureAndSubmit());
  }

  void close() {
    exit(0);
  }

  Future<void> dispose() async {
    await _serialSubscription?.cancel();
    _serialSubscription = null;
    await _serialInput?.dispose();
    _serialInput = null;
    faceMonitor.dispose();
    await cameraService.dispose();
    await media.close();
    await audio.dispose();
    final detector = faceDetector;
    if (detector is TfliteFaceDetector) {
      await detector.dispose();
    }
    await maskClassifier.dispose();
    await cubit.close();
  }
}

/// Entry widget yang memiliki lifecycle service lalu menyerahkan widget tree
/// ke [KioskApp].
class KioskRoot extends StatefulWidget {
  const KioskRoot({super.key, required this.config});

  final AppConfig config;

  @override
  State<KioskRoot> createState() => _KioskRootState();
}

class _KioskRootState extends State<KioskRoot> {
  late final KioskServices _services;

  @override
  void initState() {
    super.initState();
    _services = KioskServices(widget.config)..start();
  }

  @override
  void dispose() {
    unawaited(_services.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KioskApp(
    cubit: _services.cubit,
    cameraService: _services.cameraService,
    media: _services.media,
    audio: _services.audio,
    faceMonitor: _services.faceMonitor,
    onCaptureRequested: _services.capture,
    onClose: _services.close,
  );
}

/// Log transisi fase saat debug; tidak mencatat data pengunjung.
class KioskBlocObserver extends BlocObserver {
  const KioskBlocObserver();

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    if (bloc is KioskCubit) {
      final previous = change.currentState as dynamic;
      final next = change.nextState as dynamic;
      debugPrint('KioskCubit ${previous.phase} -> ${next.phase}');
    }
    super.onChange(bloc, change);
  }
}

Widget bootstrapKiosk(AppConfig config) {
  if (kDebugMode) {
    Bloc.observer = const KioskBlocObserver();
  }
  return KioskRoot(config: config);
}
