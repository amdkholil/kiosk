import 'package:flutter/material.dart';

import '../../domain/checkin/visitor.dart';
import '../design/kiosk_canvas.dart';
import '../widgets/kiosk_camera_preview.dart';

class VerifyScreen extends StatelessWidget {
  const VerifyScreen({
    super.key,
    required this.visitor,
    required this.actionLabel,
    required this.onAction,
    this.cameraPreview,
    this.cameraReady = false,
    this.onClose,
    this.hideAction = false,
    this.overlay,
  });

  final VisitorDetail visitor;
  final String actionLabel;
  final VoidCallback onAction;
  final Widget? cameraPreview;
  final bool cameraReady;
  final VoidCallback? onClose;
  final bool hideAction;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final isCheckout = actionLabel == 'Check Out';
    final buttonLeft = isCheckout ? 230.0 : 260.0;
    final buttonWidth = isCheckout ? 290.0 : 231.0;

    return Scaffold(
      backgroundColor: KioskColors.background,
      body: KioskCanvas(
        onClose: onClose,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 30,
              top: 190,
              width: 691,
              height: 371,
              child: KioskCameraPreview(
                key: const Key('verify-camera'),
                preview: cameraPreview,
                ready: cameraReady,
              ),
            ),
            Positioned(
              left: 20,
              top: 590,
              width: 711,
              height: 391,
              child: Column(
                key: const Key('verify-info'),
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  Text(
                    visitor.name,
                    key: const Key('verify-name'),
                    style: KioskText.style(
                      size: 30,
                      color: KioskColors.data,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    visitor.company,
                    key: const Key('verify-company'),
                    style: KioskText.style(
                      size: 30,
                      color: KioskColors.data,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    visitor.status.label,
                    key: const Key('verify-status'),
                    style: KioskText.style(
                      size: 30,
                      color: KioskColors.data,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Positioned(
              left: 30,
              top: 1000,
              width: 691,
              height: 91,
              child: Center(
                key: const Key('verify-description-box'),
                child: Text(
                  visitor.visitForDescription,
                  key: const Key('verify-description'),
                  style: KioskText.style(
                    size: 20,
                    color: KioskColors.data,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            if (!hideAction)
              Positioned(
                left: buttonLeft,
                top: 1110,
                width: buttonWidth,
                height: 71,
                child: ElevatedButton.icon(
                  key: const Key('primary-action'),
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCheckout
                        ? KioskColors.checkout
                        : KioskColors.checkin,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(35),
                    ),
                  ),
                  icon: Image.asset(
                    'assets/images/checkin.png',
                    width: 60,
                    height: 60,
                  ),
                  label: Text(
                    actionLabel,
                    style: KioskText.style(size: 30),
                  ),
                ),
              ),
            if (overlay != null) Positioned.fill(child: overlay!),
          ],
        ),
      ),
    );
  }
}
