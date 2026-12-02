import 'package:flutter/material.dart';

/// Token warna desain kiosk dark amber.
class KioskPalette {
  const KioskPalette._();

  static const Color background = Color(0xFF0E0C09);
  static const Color surface = Color(0xFF17130E);
  static const Color elevated = Color(0xFF211A12);
  static const Color modalSurface = Color(0xFF1B1611);
  static const Color border = Color(0xFF3A2E1E);
  static const Color borderSoft = Color(0xFF241C12);

  static const Color amber = Color(0xFFF59E0B);
  static const Color amberBright = Color(0xFFFBBF24);
  static const Color amberDeep = Color(0xFFB45309);
  static const Color ink = Color(0xFF1A1206);

  static const Color text = Color(0xFFFDF6E9);
  static const Color textSecondary = Color(0xFFC9B99F);
  static const Color textMuted = Color(0xFF9A876F);

  static const Color success = Color(0xFF34D399);
  static const Color successSurface = Color(0xFF0F2A1F);
  static const Color successBorder = Color(0xFF1F5C46);
  static const Color danger = Color(0xFFF87171);
  static const Color dangerSurface = Color(0xFF2A1210);
  static const Color dangerBorder = Color(0xFF5C2420);
  static const Color dangerText = Color(0xFFFCA5A5);
}

class KioskSpacing {
  const KioskSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double page = 40;
}

class KioskRadii {
  const KioskRadii._();

  static const double icon = 12;
  static const double media = 24;
  static const double card = 32;
  static const double action = 44;
  static const double pill = 999;
}

class KioskType {
  const KioskType._();

  static const String family = 'LiberationSans';
  static const List<String> fallback = <String>['Roboto'];

  static const TextStyle display = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    color: KioskPalette.text,
  );

  static const TextStyle title = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: KioskPalette.text,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: KioskPalette.text,
  );

  static const TextStyle body = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 15,
    color: KioskPalette.textSecondary,
  );

  static const TextStyle label = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.6,
    color: KioskPalette.amber,
  );
}
