import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../../core/config/config_store.dart';
import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/kiosk_theme.dart';
import '../../../../core/ui/widgets/kiosk_modal.dart';
import '../../camera/domain/camera_service.dart';
import '../../media/presentation/kiosk_video.dart';
import '../../media/presentation/media_cubit.dart';
import '../../media/presentation/media_state.dart';
import '../../media/presentation/kiosk_video_player.dart';
import '../../face/domain/face_monitor.dart';
import '../../updater/data/updater_service.dart';
import '../domain/kiosk_action.dart';
import '../domain/kiosk_state_machine.dart';
import 'config/config_page.dart';
import 'idle/idle_screen.dart';
import 'kiosk_cubit.dart';
import 'kiosk_state.dart';
import 'modals/kiosk_status_modals.dart';
import 'modals/validating_screen.dart';
import 'verify/verify_screen.dart';
import 'widgets/hidden_code_input.dart';
import 'widgets/visible_code_input.dart';

/// Menyusun layar dasar (idle/verifikasi) dan modal status di atas kanvas yang
/// sama. State machine tidak diubah; modal diturunkan dari [KioskState.phase].
class KioskShell extends StatelessWidget {
  const KioskShell({
    super.key,
    required this.cubit,
    this.cameraService,
    this.media,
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
    this.themeController,
  });

  final KioskCubit cubit;
  final CameraService? cameraService;
  final MediaCubit? media;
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
  final KioskThemeController? themeController;

  @override
  Widget build(BuildContext context) {
    final camera = cameraService;
    if (camera == null) {
      return BlocSelector<KioskCubit, KioskState, KioskState>(
        bloc: cubit,
        selector: (state) => state,
        builder: (context, state) => _buildContent(context, state, null, false),
      );
    }
    return ListenableBuilder(
      listenable: camera.listenable,
      builder: (context, _) {
        return BlocSelector<KioskCubit, KioskState, KioskState>(
          bloc: cubit,
          selector: (state) => state,
          builder: (context, state) {
            final cameraPreview = camera.buildPreview();
            final cameraReady = camera.isReady && camera.isPreviewing;
            return _buildContent(context, state, cameraPreview, cameraReady);
          },
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    KioskState state,
    Widget? cameraPreview,
    bool cameraReady,
  ) {
        final modal = _modalFor(state);
        final showIdleInput =
            state.phase == KioskPhase.idle && cubit.config.manualEntryEnabled;
        final showHiddenInput =
            showIdleInput && !cubit.config.manualEntryVisible;

        return Material(
          color: KioskTheme.of(context).background,
          child: KioskCanvas(
            onClose: onClose,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: _baseScreen(
                    context,
                    state,
                    cameraPreview,
                    cameraReady,
                  ),
                ),
                if (modal != null)
                  Positioned.fill(
                    child: KioskScrim(child: Center(child: modal)),
                  ),
                if (showHiddenInput)
                  _hiddenInput(
                    show: !(configOpen?.value ?? false),
                    onSubmit: cubit.scan,
                  ),
              ],
            ),
          ),
        );
  }

  Widget _hiddenInput({
    required bool show,
    required Future<void> Function(String) onSubmit,
  }) {
    final input = Positioned(
      left: -2,
      top: -2,
      width: 1,
      height: 1,
      child: HiddenCodeInput(onSubmit: onSubmit),
    );
    final notifier = configOpen;
    if (notifier == null) {
      return show ? input : const SizedBox.shrink();
    }
    return ValueListenableBuilder<bool>(
      valueListenable: notifier,
      builder: (context, open, _) =>
          show && !open ? input : const SizedBox.shrink(),
    );
  }

  void _openConfigPage(BuildContext context) {
    final store = configStore;
    if (store == null) {
      return;
    }
    onOpenConfig?.call();
    final navigator = Navigator.of(context);
    final themeMode = KioskTheme.modeOf(context);
    navigator
        .push<void>(
          MaterialPageRoute<void>(
            builder: (_) => KioskTheme(
              mode: themeMode,
              child: ConfigPage(
                store: store,
                initialConfig: cubit.config,
                onClose: () => navigator.pop(),
                onRestart: onRestart ?? () async {},
                updater: updater,
                cameraService: cameraService,
                onCameraRetry: onCameraRetry,
                onCameraPreviewChanged: onCameraPreviewChanged,
              ),
            ),
          ),
        )
        .whenComplete(() => onCloseConfig?.call());
  }

  Widget _baseScreen(
    BuildContext context,
    KioskState state,
    Widget? cameraPreview,
    bool cameraReady,
  ) {
    final visitor = state.visitor;
    if (visitor == null) {
      final showVisibleInput =
          cubit.config.manualEntryEnabled && cubit.config.manualEntryVisible;
      final cubitMedia = media;
      if (cubitMedia == null) {
        return _buildIdle(context, null, showVisibleInput);
      }
      return BlocBuilder<MediaCubit, MediaState>(
        bloc: cubitMedia,
        builder: (context, mediaState) =>
            _buildIdle(context, mediaState, showVisibleInput),
      );
    }

    final isCheckout =
        state.phase == KioskPhase.checkoutReady ||
        state.lastAction == KioskAction.checkout;
    final showCheckin = state.phase == KioskPhase.checkinReady;
    final showCheckout = state.phase == KioskPhase.checkoutReady;
    final showAction = showCheckin || showCheckout;
    final actionEnabled = !showCheckin || cameraService == null || cameraReady;
    final showLiveFace =
        state.phase == KioskPhase.checkinReady ||
        state.phase == KioskPhase.capturing ||
        state.phase == KioskPhase.validating;
    final monitor = showLiveFace ? faceMonitor : null;

    final verify = VerifyScreen(
      embedded: true,
      visitor: visitor,
      actionLabel: isCheckout ? 'Check Out' : 'Check In',
      onAction: isCheckout ? cubit.requestCheckout : cubit.requestCheckin,
      cameraPreview: isCheckout ? null : cameraPreview,
      cameraReady: cameraReady,
      cameraError: cameraService?.errorMessage,
      onCameraRetry: onCameraRetry,
      faceMonitor: monitor,
      faceMonitorPaused: state.phase == KioskPhase.capturing,
      showLandmarkLabels: cubit.config.faceLandmarkLabels,
      showFaceBox: cubit.config.faceOverlayEnabled,
      hideAction: !showAction,
      actionEnabled: actionEnabled,
      onCancel: cubit.reset,
      overlay: state.phase == KioskPhase.validating
          ? ValidationOverlay(
              result: state.gateResult,
              onRetry: cubit.retryCapture,
              onOverride: state.awaitingOverride
                  ? () {
                      cubit.overrideAndSubmit();
                    }
                  : null,
            )
          : null,
    );

    if (state.phase == KioskPhase.capturing) {
      return _AutoCapture(onCapture: onCaptureRequested, child: verify);
    }
    return verify;
  }

  Widget _buildIdle(
    BuildContext context,
    MediaState? mediaState,
    bool showVisibleInput,
  ) {
    return IdleScreen(
      embedded: true,
      video: _videoLayer(mediaState),
      mediaCount: mediaState?.count ?? 1,
      activeSlide: mediaState?.index ?? 0,
      mediaTitle: mediaState?.title ?? 'Welcome to AREA31',
      mediaSubtitle: mediaState?.subtitle ?? 'Scan your pass to get started',
      manualInput: showVisibleInput
          ? VisibleCodeInput(onSubmit: cubit.scan)
          : null,
      onOpenConfig: () => _openConfigPage(context),
      onSwipeLeft: () => unawaited(media?.next()),
      onSwipeRight: () => unawaited(media?.previous()),
      onToggleTheme: themeController == null ? null : _toggleTheme,
    );
  }

  void _toggleTheme() {
    final controller = themeController;
    if (controller == null) {
      return;
    }
    controller.toggle();
    final mode = controller.value == KioskBrightness.light ? 'light' : 'dark';
    final store = configStore;
    if (store != null) {
      unawaited(
        store.save(<String, dynamic>{'theme_mode': mode}).then(
          (_) {},
          onError: (_) {},
        ),
      );
    }
  }

  Widget _videoLayer(MediaState? mediaState) {
    final image = mediaState?.image;
    if (image != null) {
      return Image(
        key: const Key('home-carousel-image'),
        image: image,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const KioskVideoPoster(),
      );
    }
    final surface = media?.videoSurface;
    final failed = mediaState?.failed ?? false;
    final poster = mediaState?.poster;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (poster != null && !failed)
          Image(
            image: poster,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                const KioskVideoPoster(),
          )
        else
          const KioskVideoPoster(),
        if (!failed && surface is VideoController)
          KioskVideoPlayer(controller: surface),
      ],
    );
  }

  Widget? _modalFor(KioskState state) {
    switch (state.phase) {
      case KioskPhase.verifying:
        return const LoadingModal(
          title: 'Verifying your pass',
          message: 'Fetching visitor details from the server.',
        );
      case KioskPhase.submitting:
        return LoadingModal(
          title: state.lastAction == KioskAction.checkout
              ? 'Checking you out'
              : 'Checking you in',
          message: 'Recording your visit with the visitor management system.',
        );
      case KioskPhase.success:
        return SuccessModal(
          visitor: state.visitor,
          action: state.lastAction,
          timeLabel: _timeLabel(),
        );
      case KioskPhase.denied:
        return DeniedModal(visitor: state.visitor, onDismiss: cubit.reset);
      case KioskPhase.error:
        return ErrorModal(
          message: state.errorMessage ?? 'Unexpected error.',
          onRetry: cubit.reset,
          onDismiss: cubit.reset,
        );
      case KioskPhase.idle:
      case KioskPhase.checkinReady:
      case KioskPhase.checkoutReady:
      case KioskPhase.capturing:
      case KioskPhase.validating:
        return null;
    }
  }

  String _timeLabel() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _AutoCapture extends StatefulWidget {
  const _AutoCapture({required this.child, this.onCapture});

  final Widget child;
  final VoidCallback? onCapture;

  @override
  State<_AutoCapture> createState() => _AutoCaptureState();
}

class _AutoCaptureState extends State<_AutoCapture> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 350), () {
      widget.onCapture?.call();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
