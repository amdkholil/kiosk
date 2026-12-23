import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/config/config_store.dart';
import 'core/ui/theme/app_theme.dart';
import 'core/ui/theme/kiosk_theme.dart';
import 'features/camera/domain/camera_service.dart';
import 'features/face/domain/face_monitor.dart';
import 'features/kiosk/domain/kiosk_action.dart';
import 'features/kiosk/domain/kiosk_state_machine.dart';
import 'features/kiosk/presentation/kiosk_cubit.dart';
import 'features/kiosk/presentation/kiosk_shell.dart';
import 'features/kiosk/presentation/kiosk_state.dart';
import 'features/media/data/kiosk_audio.dart';
import 'features/media/presentation/media_cubit.dart';
import 'features/updater/data/updater_service.dart';

/// Widget tree aplikasi. Service dirakit oleh `bootstrap.dart`.
class KioskApp extends StatelessWidget {
  const KioskApp({
    super.key,
    required this.cubit,
    required this.cameraService,
    required this.media,
    required this.audio,
    this.faceMonitor,
    this.onCaptureRequested,
    this.onClose,
    this.configStore,
    this.configOpen,
    this.onOpenConfig,
    this.onCloseConfig,
    this.onRestart,
    this.onCameraRetry,
    this.onCameraPreviewChanged,
    this.updater,
    required this.themeController,
  });

  final KioskCubit cubit;
  final CameraService cameraService;
  final MediaCubit media;
  final KioskAudio audio;
  final FaceMonitor? faceMonitor;
  final VoidCallback? onCaptureRequested;
  final VoidCallback? onClose;
  final ConfigStore? configStore;
  final ValueNotifier<bool>? configOpen;
  final VoidCallback? onOpenConfig;
  final Future<void> Function()? onCloseConfig;
  final Future<void> Function()? onRestart;
  final Future<void> Function()? onCameraRetry;
  final ValueChanged<bool>? onCameraPreviewChanged;
  final UpdaterService? updater;
  final KioskThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<KioskCubit>.value(
      value: cubit,
      child: ValueListenableBuilder<KioskBrightness>(
        valueListenable: themeController,
        builder: (context, brightness, _) {
          return MaterialApp(
            title: 'Kiosk2',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: brightness == KioskBrightness.light
                ? ThemeMode.light
                : ThemeMode.dark,
            home: KioskThemeScope(
              controller: themeController,
              child: _KioskAudioListener(
                cubit: cubit,
                media: media,
                audio: audio,
                child: KioskShell(
                  cubit: cubit,
                  cameraService: cameraService,
                  media: media,
                  faceMonitor: faceMonitor,
                  onCaptureRequested: onCaptureRequested,
                  onClose: onClose,
                  configStore: configStore,
                  configOpen: configOpen,
                  onOpenConfig: onOpenConfig,
                  onCloseConfig: onCloseConfig,
                  onRestart: onRestart,
                  onCameraRetry: onCameraRetry,
                  onCameraPreviewChanged: onCameraPreviewChanged,
                  updater: updater,
                  themeController: themeController,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Menjalankan side effect audio saat fase kiosk berubah.
class _KioskAudioListener extends StatefulWidget {
  const _KioskAudioListener({
    required this.cubit,
    required this.media,
    required this.audio,
    required this.child,
  });

  final KioskCubit cubit;
  final MediaCubit media;
  final KioskAudio audio;
  final Widget child;

  @override
  State<_KioskAudioListener> createState() => _KioskAudioListenerState();
}

class _KioskAudioListenerState extends State<_KioskAudioListener> {
  KioskPhase _previous = KioskPhase.idle;

  @override
  Widget build(BuildContext context) {
    return BlocListener<KioskCubit, KioskState>(
      bloc: widget.cubit,
      listenWhen: (previous, current) => previous.phase != current.phase,
      listener: (context, state) {
        final previous = _previous;
        _previous = state.phase;
        _onPhaseChanged(previous, state);
      },
      child: widget.child,
    );
  }

  void _onPhaseChanged(KioskPhase previous, KioskState state) {
    final phase = state.phase;
    if (phase == KioskPhase.idle) {
      unawaited(widget.media.play());
    } else {
      unawaited(widget.media.pause());
    }

    switch (phase) {
      case KioskPhase.success:
        unawaited(
          widget.audio.play(
            state.lastAction == KioskAction.checkout
                ? 'assets/audio/checkout.mp3'
                : 'assets/audio/checkin.mp3',
          ),
        );
        break;
      case KioskPhase.denied:
        unawaited(widget.audio.play('assets/audio/denied.mp3'));
        break;
      case KioskPhase.error:
        final message = (state.errorMessage ?? '').toLowerCase();
        unawaited(
          widget.audio.play(
            message.contains('model') || message.contains('deteksi')
                ? 'assets/audio/noface.mp3'
                : 'assets/audio/connection_failed.mp3',
          ),
        );
        break;
      case KioskPhase.checkinReady:
        if (previous == KioskPhase.validating) {
          unawaited(widget.audio.play('assets/audio/noface.mp3'));
        }
        break;
      default:
        break;
    }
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
