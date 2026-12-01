import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/checkin/kiosk_controller.dart';
import '../domain/checkin/kiosk_state.dart';
import '../platform/camera/camera_service.dart';
import '../platform/media/kiosk_media.dart';
import 'screens/denied_screen.dart';
import 'screens/error_screen.dart';
import 'screens/idle_screen.dart';
import 'screens/loading_screen.dart';
import 'screens/success_screen.dart';
import 'screens/validating_screen.dart';
import 'screens/verify_screen.dart';
import 'widgets/hidden_code_input.dart';
import 'widgets/kiosk_video_player.dart';
import 'widgets/visible_code_input.dart';

class KioskShell extends StatelessWidget {
  const KioskShell({
    super.key,
    required this.controller,
    this.cameraService,
    this.media,
    this.onCaptureRequested,
    this.onClose,
  });

  final KioskController controller;
  final CameraService? cameraService;
  final KioskMedia? media;
  final VoidCallback? onCaptureRequested;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable?>[
        controller,
        cameraService?.listenable,
      ]),
      builder: (context, _) {
        final screen = _screenFor(context);
        final showManualInput =
            controller.phase == KioskPhase.idle &&
            controller.config.manualEntryEnabled;
        final showHiddenInput =
            showManualInput && !controller.config.manualEntryVisible;
        return Stack(
          children: <Widget>[
            Positioned.fill(child: screen),
            if (showHiddenInput)
              Positioned(
                left: -2,
                top: -2,
                width: 1,
                height: 1,
                child: HiddenCodeInput(onSubmit: controller.scan),
              ),
          ],
        );
      },
    );
  }

  Widget _screenFor(BuildContext context) {
    final cameraPreview = cameraService?.buildPreview();
    final cameraReady = cameraService?.isReady ?? false;

    switch (controller.phase) {
      case KioskPhase.idle:
        final showVisibleInput =
            controller.config.manualEntryEnabled &&
            controller.config.manualEntryVisible;
        return IdleScreen(
          onClose: onClose,
          video: media == null
              ? null
              : KioskVideoPlayer(controller: media!.videoController),
          manualInput: showVisibleInput
              ? VisibleCodeInput(onSubmit: controller.scan)
              : null,
        );
      case KioskPhase.verifying:
        return LoadingScreen(
          message: 'Checking visitor data...',
          onClose: onClose,
        );
      case KioskPhase.checkinReady:
        final visitor = controller.visitor;
        if (visitor == null) {
          return LoadingScreen(
            message: 'Loading visitor data...',
            onClose: onClose,
          );
        }
        return VerifyScreen(
          visitor: visitor,
          actionLabel: 'Check In',
          onAction: controller.requestCheckin,
          cameraPreview: cameraPreview,
          cameraReady: cameraReady,
          onClose: onClose,
        );
      case KioskPhase.checkoutReady:
        final visitor = controller.visitor;
        if (visitor == null) {
          return LoadingScreen(
            message: 'Loading visitor data...',
            onClose: onClose,
          );
        }
        return VerifyScreen(
          visitor: visitor,
          actionLabel: 'Check Out',
          onAction: () {
            controller.requestCheckout();
          },
          cameraPreview: cameraPreview,
          cameraReady: cameraReady,
          onClose: onClose,
        );
      case KioskPhase.capturing:
        final visitor = controller.visitor;
        if (visitor == null) {
          return LoadingScreen(
            message: 'Loading visitor data...',
            onClose: onClose,
          );
        }
        return _AutoCapture(
          onCapture: onCaptureRequested,
          child: VerifyScreen(
            visitor: visitor,
            actionLabel: 'Check In',
            onAction: () {},
            hideAction: true,
            cameraPreview: cameraPreview,
            cameraReady: cameraReady,
            onClose: onClose,
          ),
        );
      case KioskPhase.validating:
        final visitor = controller.visitor;
        if (visitor == null) {
          return LoadingScreen(
            message: 'Validating photo...',
            onClose: onClose,
          );
        }
        return VerifyScreen(
          visitor: visitor,
          actionLabel: 'Check In',
          onAction: () {},
          hideAction: true,
          cameraPreview: cameraPreview,
          cameraReady: cameraReady,
          onClose: onClose,
          overlay: ValidationOverlay(
            result: controller.gateResult,
            onRetry: controller.retryCapture,
            onOverride: controller.awaitingOverride
                ? () {
                    controller.overrideAndSubmit();
                  }
                : null,
          ),
        );
      case KioskPhase.submitting:
        return LoadingScreen(
          message: 'Sending data to server...',
          onClose: onClose,
        );
      case KioskPhase.success:
        return SuccessScreen(
          message: controller.successMessage,
          visitor: controller.visitor,
          cameraPreview: cameraPreview,
          cameraReady: cameraReady,
          onClose: onClose,
        );
      case KioskPhase.denied:
        return DeniedScreen(visitor: controller.visitor, onClose: onClose);
      case KioskPhase.error:
        return ErrorScreen(
          message: controller.errorMessage ?? 'Unexpected error.',
          onClose: onClose,
        );
    }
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
