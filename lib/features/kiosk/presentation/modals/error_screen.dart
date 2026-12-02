import 'package:flutter/material.dart';

import '../../../../core/ui/canvas/kiosk_canvas.dart';

class ErrorScreen extends StatelessWidget {
  const ErrorScreen({
    super.key,
    required this.message,
    this.onClose,
  });

  final String message;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KioskColors.background,
      body: KioskCanvas(
        onClose: onClose,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 20,
              top: 390,
              width: 731,
              height: 831,
              child: Center(
                child: Text(
                  message,
                  key: const Key('error-message'),
                  style: KioskText.style(
                    size: 45,
                    color: KioskColors.red,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            Positioned(
              left: 200,
              top: 850,
              width: 301,
              height: 401,
              child: Image.asset(
                'assets/images/no_wifi.png',
                key: const Key('error-icon'),
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
