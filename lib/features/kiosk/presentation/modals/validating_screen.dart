import 'package:flutter/material.dart';

import '../../../face/domain/face_visibility.dart';
import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/kiosk_theme.dart';

class ValidationOverlay extends StatelessWidget {
  const ValidationOverlay({
    super.key,
    required this.result,
    required this.onRetry,
    this.onOverride,
  });

  final FaceVisibilityResult? result;
  final VoidCallback onRetry;
  final VoidCallback? onOverride;

  @override
  Widget build(BuildContext context) {
    final current = result;
    if (current == null) {
      return const SizedBox.shrink();
    }
    final isWarning = current.decision == GateDecision.warn;

    return Stack(
      children: <Widget>[
        Positioned(
          left: 30,
          top: 350,
          width: 691,
          height: 371,
          child: Container(
            color: Colors.black.withValues(alpha: 0.75),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  isWarning
                      ? 'Please check your photo'
                      : 'Photo does not meet requirements',
                  key: const Key('validating-title'),
                  style: KioskText.style(
                    size: 40,
                    color: isWarning ? KioskTheme.of(context).yellow : KioskTheme.of(context).red,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                for (final message in current.feedback)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      message,
                      style: KioskText.style(
                        size: 22,
                        color: KioskTheme.of(context).yellow,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (isWarning && onOverride != null)
          Positioned(
            left: 80,
            top: 1050,
            width: 280,
            height: 71,
            child: ElevatedButton(
              key: const Key('override-button'),
              onPressed: onOverride,
              style: ElevatedButton.styleFrom(
                backgroundColor: KioskTheme.of(context).checkout,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(35),
                ),
              ),
              child: Text(
                'Continue (Override)',
                style: KioskText.style(size: 18),
              ),
            ),
          ),
        Positioned(
          left: onOverride != null ? 400 : 260,
          top: 1050,
          width: onOverride != null ? 280 : 231,
          height: 71,
          child: ElevatedButton(
            key: const Key('retry-button'),
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: KioskTheme.of(context).checkin,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(35),
              ),
            ),
            child: Text('Try Again', style: KioskText.style(size: 20)),
          ),
        ),
      ],
    );
  }
}
