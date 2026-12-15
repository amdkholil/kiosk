import 'package:flutter/material.dart';

import '../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../core/ui/theme/kiosk_theme.dart';

class KioskVideoPoster extends StatelessWidget {
  const KioskVideoPoster({super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/intro_poster.jpg',
      key: const Key('home-video-poster'),
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return ColoredBox(
          color: KioskTheme.of(context).background,
          child: Center(
            child: Text(
              'Video sambutan',
              style: KioskText.style(
                size: 20,
                color: KioskTheme.of(context).textSecondary,
              ),
            ),
          ),
        );
      },
    );
  }
}
