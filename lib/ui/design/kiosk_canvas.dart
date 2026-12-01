import 'package:flutter/material.dart';

const double kioskWidth = 768;
const double kioskHeight = 1366;

class KioskColors {
  const KioskColors._();

  static const Color background = Color(0xFF1F1000);
  static const Color yellow = Color(0xFFFFFF00);
  static const Color cyan = Color(0xFF00FFFF);
  static const Color data = Color(0xFFB8BE33);
  static const Color checkin = Color(0xFF00BFFF);
  static const Color checkout = Color(0xFFFF0000);
  static const Color red = Color(0xFFFF0000);
}

class KioskText {
  const KioskText._();

  static const String family = 'LiberationSans';
  static const List<String> fallback = <String>['Roboto'];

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
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: kioskWidth,
            height: kioskHeight,
            child: Stack(
              children: <Widget>[
                Positioned.fill(child: child),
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
