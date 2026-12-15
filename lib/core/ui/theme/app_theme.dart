import 'package:flutter/material.dart';

import 'design_tokens.dart';
import 'kiosk_theme.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: KioskPalette.amber,
      brightness: Brightness.dark,
    ).copyWith(
      surface: KioskPalette.surface,
      primary: KioskPalette.amber,
      onPrimary: KioskPalette.ink,
      secondary: KioskPalette.amberBright,
      onSecondary: KioskPalette.ink,
      error: KioskPalette.danger,
      onError: KioskPalette.ink,
      outline: KioskPalette.border,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: KioskPalette.background,
      fontFamily: KioskType.family,
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: KioskPalette.text,
        ),
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: KioskPalette.text,
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: KioskPalette.text,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          color: KioskPalette.textSecondary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          color: KioskPalette.textSecondary,
        ),
        labelSmall: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.6,
          color: KioskPalette.amber,
        ),
      ),
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: KioskPalette.amber,
      brightness: Brightness.light,
    ).copyWith(
      surface: KioskThemeData.light.surface,
      primary: KioskThemeData.light.amber,
      onPrimary: KioskThemeData.light.ink,
      secondary: KioskThemeData.light.amberBright,
      onSecondary: KioskThemeData.light.ink,
      error: KioskThemeData.light.danger,
      onError: Colors.white,
      outline: KioskThemeData.light.border,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: KioskThemeData.light.background,
      fontFamily: KioskType.family,
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1C1917),
        ),
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1C1917),
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1C1917),
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          color: Color(0xFF57534E),
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          color: Color(0xFF57534E),
        ),
        labelSmall: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.6,
          color: Color(0xFF92400E),
        ),
      ),
    );
  }
}
