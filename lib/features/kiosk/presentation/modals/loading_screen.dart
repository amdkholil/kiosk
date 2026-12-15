import 'package:flutter/material.dart';

import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/kiosk_theme.dart';

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key, required this.message, this.onClose});

  final String message;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KioskTheme.of(context).background,
      body: KioskCanvas(
        onClose: onClose,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(color: KioskTheme.of(context).cyan),
              const SizedBox(height: 32),
              Text(
                message,
                key: const Key('loading-message'),
                style: KioskText.style(size: 30),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
