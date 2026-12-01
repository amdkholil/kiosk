import 'dart:async';
import 'dart:io' show Platform, exit;

import 'package:flutter/material.dart';

import 'core/clock/clock.dart';
import 'core/config/app_config.dart';
import 'core/logging/redacting_logger.dart';
import 'data/crm/crm_api.dart';
import 'data/crm/dio_transport.dart';
import 'domain/checkin/kiosk_controller.dart';
import 'domain/checkin/kiosk_state.dart';
import 'domain/face/face_landmark_detector.dart';
import 'domain/face/face_visibility.dart';
import 'domain/face/multi_frame_gate.dart';
import 'domain/face/shadow_mode_recorder.dart';
import 'platform/camera/camera_service.dart';
import 'platform/camera/demo_camera_service.dart';
import 'platform/camera/windows_camera_service.dart';
import 'platform/capture/capture_flow.dart';
import 'platform/face/demo_face_detector.dart';
import 'platform/face/tflite_face_detector.dart';
import 'platform/media/kiosk_media.dart';
import 'ui/app_theme.dart';
import 'ui/kiosk_shell.dart';

class KioskApp extends StatefulWidget {
  const KioskApp({super.key, required this.config});

  final AppConfig config;

  @override
  State<KioskApp> createState() => _KioskAppState();
}

class _KioskAppState extends State<KioskApp> {
  late final KioskController _controller;
  late final CameraService _cameraService;
  late final FaceLandmarkDetector _faceDetector;
  late final CaptureFlow _captureFlow;
  late final KioskMedia _media;
  KioskPhase? _lastPhase;

  @override
  void initState() {
    super.initState();
    final config = widget.config;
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
    _controller = KioskController(
      config: config,
      crmClient: crmApi,
      timeSync: TimeSyncService(),
      policy: policy,
      gate: gate,
      shadowRecorder: shadowRecorder,
    );
    final useDemoServices = !Platform.isWindows ||
        const bool.fromEnvironment('KIOSK_DEMO');
    _cameraService = useDemoServices
        ? DemoCameraService()
        : WindowsCameraService(config: config);
    _faceDetector = useDemoServices
        ? const DemoFaceDetector()
        : TfliteFaceDetector();
    _captureFlow = CaptureFlow(
      controller: _controller,
      camera: _cameraService,
      detector: _faceDetector,
    );
    _media = KioskMedia();
    _lastPhase = KioskPhase.idle;
    _controller.addListener(_onKioskChanged);
    unawaited(_media.initialize().then((_) => _media.playWelcome()));
    unawaited(_cameraService.initialize());
  }

  void _onKioskChanged() {
    final phase = _controller.phase;
    if (phase == _lastPhase) {
      return;
    }
    final previous = _lastPhase;
    _lastPhase = phase;

    if (phase == KioskPhase.idle) {
      unawaited(_media.playWelcome());
    } else {
      unawaited(_media.pauseWelcome());
    }

    switch (phase) {
      case KioskPhase.success:
        final checkout = _controller.lastAction == KioskAction.checkout;
        unawaited(
          _media.playAudio(
            checkout
                ? 'assets/audio/checkout.mp3'
                : 'assets/audio/checkin.mp3',
          ),
        );
        break;
      case KioskPhase.denied:
        unawaited(_media.playAudio('assets/audio/denied.mp3'));
        break;
      case KioskPhase.error:
        final message = (_controller.errorMessage ?? '').toLowerCase();
        unawaited(
          _media.playAudio(
            message.contains('model') || message.contains('deteksi')
                ? 'assets/audio/noface.mp3'
                : 'assets/audio/connection_failed.mp3',
          ),
        );
        break;
      case KioskPhase.checkinReady:
        if (previous == KioskPhase.validating) {
          unawaited(_media.playAudio('assets/audio/noface.mp3'));
        }
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onKioskChanged);
    unawaited(_cameraService.dispose());
    unawaited(_media.dispose());
    final detector = _faceDetector;
    if (detector is TfliteFaceDetector) {
      unawaited(detector.dispose());
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kiosk2',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: KioskShell(
        controller: _controller,
        cameraService: _cameraService,
        media: _media,
        onCaptureRequested: () {
          _captureFlow.captureAndSubmit();
        },
        onClose: () {
          exit(0);
        },
      ),
    );
  }
}

class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'Konfigurasi tidak valid:\n\n$message',
              key: const Key('config-error'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
