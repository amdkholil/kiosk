import 'dart:async';
import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/clock/clock.dart';
import 'core/config/app_config.dart';
import 'core/config/config_store.dart';
import 'core/logging/kiosk_file_logger.dart';
import 'core/logging/redacting_logger.dart';
import 'features/camera/data/demo_camera_service.dart';
import 'features/camera/data/uvc_camera_service.dart';
import 'features/camera/domain/camera_backend.dart';
import 'features/camera/domain/camera_service.dart';
import 'features/face/data/demo_face_detector.dart';
import 'features/face/data/isolate_face_detector.dart';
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
import 'features/kiosk/presentation/kiosk_state.dart';
import 'features/kiosk/domain/kiosk_state_machine.dart';
import 'features/media/data/carousel_repository.dart';
import 'features/media/data/kiosk_audio.dart';
import 'features/media/data/media_kit_player.dart';
import 'features/media/presentation/media_cubit.dart';
import 'features/updater/data/updater_service.dart';
import 'core/ui/theme/kiosk_theme.dart';

/// Composition root: merakit seluruh service kiosk dari [AppConfig].
///
/// Widget tree tidak membuat service sendiri; ia hanya menerima [KioskServices]
/// yang sudah siap dipakai.
KioskBrightness _initialBrightness(AppConfig config) {
  try {
    return KioskBrightness.parse(config.themeMode);
  } on FormatException {
    return KioskBrightness.dark;
  }
}
class KioskServices {
  KioskServices(this.config, {this.configStore}) {
    themeController = KioskThemeController(_initialBrightness(config));
    updater = UpdaterService(
      repo: 'amdkholil/kiosk',
      skipTlsVerify: config.tlsSkipVerify,
    );
    final transport = _transport = DioTransport(
      connectTimeout: config.requestTimeout,
      skipTlsVerify: config.tlsSkipVerify,
    );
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
        : IsolateFaceDetector();
    maskClassifier = TfliteLowerFaceClassifier();
    captureFlow = CaptureFlow(
      cubit: cubit,
      camera: cameraService,
      detector: faceDetector,
      maskClassifier: maskClassifier,
    );
    faceMonitor = FaceMonitor(camera: cameraService, detector: faceDetector);
    _cameraWasReady = cameraService.isReady;
    cameraService.listenable.addListener(_onCameraStateChanged);
    configOpen.addListener(_onConfigOpenChanged);
    _cubitSubscription = cubit.stream.listen(_onKioskState);
    audio = KioskAudio();
    media = MediaCubit(
      items: config.welcomeMedia,
      player: MediaKitPlayer(),
      repository: CarouselRepository(config: config, transport: transport),
    );
  }

  StreamSubscription<KioskState>? _cubitSubscription;
  bool _disposed = false;
  bool _phaseNeedsPreview = false;
  bool _configPreviewOpen = false;
  bool _cameraWasReady = false;

  void _onKioskState(KioskState state) {
    final phase = state.phase;
    _phaseNeedsPreview =
        phase == KioskPhase.checkinReady ||
        phase == KioskPhase.capturing ||
        phase == KioskPhase.validating;
    _applyCameraDemand();
  }

  void _onConfigOpenChanged() => _applyCameraDemand();

  void _onCameraStateChanged() {
    final ready = cameraService.isReady;
    final becameReady = ready && !_cameraWasReady;
    _cameraWasReady = ready;
    if (becameReady) {
      _applyCameraDemand();
    }
  }

  /// Satu-satunya penentu stream preview ON/OFF: fase check-in atau modal
  /// Preview Kamera, dengan halaman config tanpa modal selalu OFF.
  void _applyCameraDemand() {
    if (_disposed) {
      return;
    }
    final phase = cubit.state.phase;
    final phaseDemand = _phaseNeedsPreview && !configOpen.value;
    final wantsPreview = phaseDemand || _configPreviewOpen;
    if (wantsPreview) {
      if (phaseDemand && phase != KioskPhase.capturing) {
        faceMonitor.start();
      } else if (!phaseDemand) {
        faceMonitor.stop();
      }
      if (cameraService.isReady) {
        unawaited(cameraService.activatePreview());
      }
      return;
    }
    faceMonitor.stop();
    unawaited(cameraService.deactivatePreview());
  }

  /// Dipanggil modal Preview Kamera di halaman config saat buka/tutup.
  void setConfigPreviewOpen(bool active) {
    if (_disposed || _configPreviewOpen == active) {
      return;
    }
    _configPreviewOpen = active;
    _applyCameraDemand();
  }

  final AppConfig config;
  final ConfigStore? configStore;
  final ValueNotifier<bool> configOpen = ValueNotifier<bool>(false);
  late final DioTransport _transport;
  late final KioskCubit cubit;
  late final CameraService cameraService;
  late final FaceLandmarkDetector faceDetector;
  late final LowerFaceClassifier maskClassifier;
  late final CaptureFlow captureFlow;
  late final FaceMonitor faceMonitor;
  late final MediaCubit media;
  late final KioskAudio audio;
  late final UpdaterService updater;
  late final KioskThemeController themeController;
  SerialQrInputSource? _serialInput;
  StreamSubscription<String>? _serialSubscription;

  void start() {
    unawaited(media.start());
    unawaited(_startCameraWithRetry());
    _startSerialIfConfigured();
  }

  Future<void> _startCameraWithRetry() async {
    if (_disposed) {
      return;
    }
    await cameraService.initialize();
    if (_disposed || cameraService.isReady) {
      return;
    }
    const delays = <Duration>[
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 15),
    ];
    for (final delay in delays) {
      await Future<void>.delayed(delay);
      if (_disposed || cameraService.isReady) {
        return;
      }
      final svc = cameraService;
      try {
        if (svc is UvcCameraService) {
          await svc.retry();
        } else {
          await svc.initialize();
        }
      } catch (_) {
        // Pesan error sudah tersedia via cameraService.errorMessage.
      }
      if (_disposed || cameraService.isReady) {
        return;
      }
    }
  }

  Future<void> retryCamera() async {
    if (_disposed) {
      return;
    }
    final svc = cameraService;
    try {
      if (!svc.isReady) {
        if (svc is UvcCameraService) {
          await svc.retry();
        } else {
          await svc.initialize();
        }
      }
    } catch (_) {
      // Biarkan errorMessage yang bicara ke UI.
    }
    _applyCameraDemand();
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

  void openConfig() {
    configOpen.value = true;
    unawaited(media.pause());
    _serialSubscription?.pause();
    final serial = _serialInput;
    if (serial != null) {
      unawaited(serial.stop());
    }
  }

  Future<void> closeConfig() async {
    configOpen.value = false;
    await media.play();
    final serial = _serialInput;
    if (serial != null) {
      await _startSerial(serial);
      if (!serial.isOpen) {
        debugPrint(
          'Scanner serial $serial.portName belum aktif setelah config ditutup; '
          'input manual/HID tetap tersedia.',
        );
      }
    }
    _serialSubscription?.resume();
  }

  void close() {
    exit(0);
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _configPreviewOpen = false;
    configOpen.removeListener(_onConfigOpenChanged);
    cameraService.listenable.removeListener(_onCameraStateChanged);
    await _cubitSubscription?.cancel();
    _cubitSubscription = null;
    configOpen.dispose();
    themeController.dispose();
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
    } else if (detector is IsolateFaceDetector) {
      await detector.dispose();
    }
    await maskClassifier.dispose();
    _transport.close();
    updater.close();
    await cubit.close();
  }
}

/// Entry widget yang memiliki lifecycle service lalu menyerahkan widget tree
/// ke [KioskApp].
class KioskRoot extends StatefulWidget {
  const KioskRoot({super.key, required this.config, this.configStore});

  final AppConfig config;
  final ConfigStore? configStore;

  @override
  State<KioskRoot> createState() => _KioskRootState();
}

class _KioskRootState extends State<KioskRoot> {
  late final KioskServices _services;

  @override
  void initState() {
    super.initState();
    _services = KioskServices(widget.config, configStore: widget.configStore)
      ..start();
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
    configStore: _services.configStore,
    configOpen: _services.configOpen,
    onOpenConfig: _services.openConfig,
    onCloseConfig: _services.closeConfig,
    onRestart: _restartApp,
    onCameraRetry: _services.retryCamera,
    onCameraPreviewChanged: _services.setConfigPreviewOpen,
    updater: _services.updater,
    themeController: _services.themeController,
  );
  Future<void> _restartApp() async {
    try {
      final executable = File(Platform.resolvedExecutable);
      await Process.start(
        Platform.resolvedExecutable,
        const <String>[],
        workingDirectory: executable.parent.path,
        mode: ProcessStartMode.detached,
      );
    } catch (error) {
      debugPrint('Gagal menjalankan ulang aplikasi: $error');
    }
    exit(0);
  }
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

Widget bootstrapKiosk(AppConfig config, {ConfigStore? configStore}) {
  installFileLogging();
  if (kDebugMode) {
    Bloc.observer = const KioskBlocObserver();
  }
  return KioskRoot(config: config, configStore: configStore);
}

bool _fileLoggingInstalled = false;

/// Memasang logger file harian sebagai sink `debugPrint`, error global, dan
/// membersihkan log yang melewati retensi 7 hari saat startup.
void installFileLogging() {
  if (_fileLoggingInstalled) {
    return;
  }
  _fileLoggingInstalled = true;
  final logger = KioskFileLogger();
  KioskFileLogger.shared = logger;
  logger.cleanupExpired();

  final originalDebugPrint = debugPrint;
  var suppressFileLog = false;
  debugPrint = (String? message, {int? wrapWidth}) {
    if (!suppressFileLog && message != null && message.isNotEmpty) {
      logger.info(message);
    }
    originalDebugPrint(message, wrapWidth: wrapWidth);
  };

  final originalOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    logger.error(
      'FlutterError: ${details.exceptionAsString()}',
      data: <String, Object?>{
        'library': details.library,
        if (details.context != null)
          'context': details.context!.toDescription(),
      },
    );
    suppressFileLog = true;
    try {
      originalOnError?.call(details);
    } finally {
      suppressFileLog = false;
    }
  };

  final originalPlatformError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    logger.error(
      'Uncaught error: $error',
      data: <String, Object?>{'stack': stack.toString()},
    );
    return originalPlatformError?.call(error, stack) ?? false;
  };
}
