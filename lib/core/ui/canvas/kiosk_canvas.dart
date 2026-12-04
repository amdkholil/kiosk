import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

const double kioskWidth = 768;
const double kioskHeight = 1366;

class KioskColors {
  const KioskColors._();

  static const Color background = KioskPalette.background;
  static const Color surface = KioskPalette.surface;
  static const Color elevated = KioskPalette.elevated;
  static const Color border = KioskPalette.border;
  static const Color borderSoft = KioskPalette.borderSoft;
  static const Color amber = KioskPalette.amber;
  static const Color amberBright = KioskPalette.amberBright;
  static const Color ink = KioskPalette.ink;
  static const Color text = KioskPalette.text;
  static const Color textSecondary = KioskPalette.textSecondary;
  static const Color textMuted = KioskPalette.textMuted;
  static const Color success = KioskPalette.success;
  static const Color danger = KioskPalette.danger;

  // Alias lama agar layar yang belum dimigrasikan tetap berjalan.
  static const Color yellow = KioskPalette.amberBright;
  static const Color cyan = KioskPalette.amber;
  static const Color data = KioskPalette.textSecondary;
  static const Color checkin = KioskPalette.amber;
  static const Color checkout = KioskPalette.amberDeep;
  static const Color red = KioskPalette.danger;
}

class KioskText {
  const KioskText._();

  static const String family = KioskType.family;
  static const List<String> fallback = KioskType.fallback;

  static TextStyle style({
    double size = 30,
    Color color = Colors.white,
    FontWeight weight = FontWeight.normal,
  }) {
    return TextStyle(
      fontFamily: family,
      fontFamilyFallback: fallback,
      fontSize: size,
      color: color,
      fontWeight: weight,
    );
  }
}

class KioskCanvas extends StatelessWidget {
  const KioskCanvas({
    super.key,
    required this.child,
    this.onClose,
  });

  final Widget child;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: KioskColors.background,
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: kioskWidth,
            height: kioskHeight,
            child: Stack(
              children: <Widget>[
                Positioned.fill(child: child),
                if (onClose != null)
                  Positioned(
                    left: 10,
                    top: 1250,
                    width: 71,
                    height: 91,
                    child: GestureDetector(
                      key: const Key('kiosk-close'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onClose,
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
