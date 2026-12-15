import 'package:flutter/material.dart';

import '../canvas/kiosk_canvas.dart';
import '../theme/kiosk_theme.dart';

/// Logo header AREA31.
///
/// Varian terang memakai `logo_header_light.png` (teks digambar ulang gelap),
/// varian gelap memakai aset asli. Tanpa container/latar tambahan.
class KioskLogo extends StatelessWidget {
  const KioskLogo({super.key, this.width = 294, this.height = 74});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = KioskTheme.of(context);
    return Image.asset(
      theme.brightness == KioskBrightness.light
          ? 'assets/logo_header_light.png'
          : 'assets/logo_header.png',
      width: width,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Text(
        'AREA31',
        style: KioskText.style(
          size: 30,
          color: theme.amber,
          weight: FontWeight.bold,
        ),
      ),
    );
  }
}
