import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00BFFF),
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF1F1000),
      textTheme: const TextTheme(
        displaySmall: TextStyle(fontSize: 42, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(fontSize: 32, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(fontSize: 22),
        bodyMedium: TextStyle(fontSize: 18),
      ),
    );
  }
}
