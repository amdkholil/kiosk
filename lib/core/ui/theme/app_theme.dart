import 'package:flutter/material.dart';

import 'design_tokens.dart';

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
}
