import 'package:flutter/material.dart';

import '../../domain/visitor.dart';
import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../camera/presentation/kiosk_camera_preview.dart';

class SuccessScreen extends StatelessWidget {
  const SuccessScreen({
    super.key,
    required this.message,
    this.visitor,
    this.cameraPreview,
    this.cameraReady = false,
    this.onClose,
  });

  final String message;
  final VisitorDetail? visitor;
  final Widget? cameraPreview;
  final bool cameraReady;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final current = visitor;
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
                preview: cameraPreview,
                ready: cameraReady,
              ),
            ),
            Positioned(
              left: 20,
              top: 590,
              width: 711,
              height: 80,
              child: Center(
                child: Text(
                  message,
                  key: const Key('success-message'),
                  style: KioskText.style(
                    size: 22,
                    color: KioskColors.cyan,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            Positioned(
              left: 20,
              top: 680,
              width: 711,
              height: 250,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  Text(
                    current?.name ?? '',
                    style: KioskText.style(
                      size: 30,
                      color: KioskColors.data,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    current?.company ?? '',
                    style: KioskText.style(
                      size: 30,
                      color: KioskColors.data,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    current?.status.label ?? '',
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
              top: 950,
              width: 691,
              height: 91,
              child: Center(
                child: Text(
                  current?.visitForDescription ?? '',
                  style: KioskText.style(
                    size: 20,
                    color: KioskColors.data,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
