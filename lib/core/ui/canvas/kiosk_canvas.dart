import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';
import '../theme/kiosk_theme.dart';

const double kioskWidth = 768;
const double kioskHeight = 1366;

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
      color: KioskTheme.of(context).background,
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
