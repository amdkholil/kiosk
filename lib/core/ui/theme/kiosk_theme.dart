import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Kecerahan tema kiosk. Disimpan sebagai string di config (`theme_mode`).
enum KioskBrightness { dark, light;

  static KioskBrightness parse(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'light':
        return KioskBrightness.light;
      case 'dark':
        return KioskBrightness.dark;
      default:
        throw FormatException('theme_mode tidak dikenal: $raw');
    }
  }

  String get name => toString().split('.').last;
}

/// Kumpulan token warna runtime. Pilih varian lewat [KioskTheme.of].
///
/// Field disengaja sejajar dengan `KioskColors` agar migrasi call-site
/// berupa penggantian mekanis `KioskTheme.of(context).x` menjadi
/// `KioskTheme.of(context).x`.
class KioskThemeData {
  const KioskThemeData({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.elevated,
    required this.modalSurface,
    required this.border,
    required this.borderSoft,
    required this.amber,
    required this.amberBright,
    required this.amberDeep,
    required this.ink,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.successSurface,
    required this.successBorder,
    required this.danger,
    required this.dangerSurface,
    required this.dangerBorder,
    required this.dangerText,
    required this.scrim,
    required this.viewfinderDeep,
    required this.viewfinderMid,
    required this.viewfinderPanel,
    required this.demoBackground,
    required this.chipAmberSurface,
    required this.chipAmberBorder,
    required this.successText,
  });

  static const dark = KioskThemeData(
    brightness: KioskBrightness.dark,
    background: KioskPalette.background,
    surface: KioskPalette.surface,
    elevated: KioskPalette.elevated,
    modalSurface: KioskPalette.modalSurface,
    border: KioskPalette.border,
    borderSoft: KioskPalette.borderSoft,
    amber: KioskPalette.amber,
    amberBright: KioskPalette.amberBright,
    amberDeep: KioskPalette.amberDeep,
    ink: KioskPalette.ink,
    text: KioskPalette.text,
    textSecondary: KioskPalette.textSecondary,
    textMuted: KioskPalette.textMuted,
    success: KioskPalette.success,
    successSurface: KioskPalette.successSurface,
    successBorder: KioskPalette.successBorder,
    danger: KioskPalette.danger,
    dangerSurface: KioskPalette.dangerSurface,
    dangerBorder: KioskPalette.dangerBorder,
    dangerText: KioskPalette.dangerText,
    scrim: Color(0xFF2A2118),
    viewfinderDeep: Color(0xFF0B0906),
    viewfinderMid: Color(0xFF2E2517),
    viewfinderPanel: Color(0xFF1E1710),
    demoBackground: Color(0xFF101820),
    chipAmberSurface: Color(0xFF2A1F10),
    chipAmberBorder: Color(0xFF4A3A1E),
    successText: Color(0xFF6EE7B7),
  );

  static const light = KioskThemeData(
    brightness: KioskBrightness.light,
    background: Color(0xFFFFFBEB),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFFCF6F0),
    modalSurface: Color(0xFFFFFFFF),
    border: Color(0xFFEADBC0),
    borderSoft: Color(0xFFF3E7CF),
    amber: Color(0xFFD97706),
    amberBright: Color(0xFFF59E0B),
    amberDeep: Color(0xFFB45309),
    ink: Color(0xFF1A1206),
    text: Color(0xFF1C1917),
    textSecondary: Color(0xFF57534E),
    textMuted: Color(0xFF78716C),
    success: Color(0xFF047857),
    successSurface: Color(0xFFECFDF5),
    successBorder: Color(0xFFA7F3D0),
    danger: Color(0xFFB91C1C),
    dangerSurface: Color(0xFFFEF2F2),
    dangerBorder: Color(0xFFFECACA),
    dangerText: Color(0xFF7F1D1D),
    scrim: Color(0xFF2A2118),
    viewfinderDeep: Color(0xFF0B0906),
    viewfinderMid: Color(0xFF2E2517),
    viewfinderPanel: Color(0xFF1E1710),
    demoBackground: Color(0xFF101820),
    chipAmberSurface: Color(0xFFFEF3C7),
    chipAmberBorder: Color(0xFFD97706),
    successText: Color(0xFF047857),
  );

  final KioskBrightness brightness;
  final Color background;
  final Color surface;
  final Color elevated;
  final Color modalSurface;
  final Color border;
  final Color borderSoft;
  final Color amber;
  final Color amberBright;
  final Color amberDeep;
  final Color ink;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color success;
  final Color successSurface;
  final Color successBorder;
  final Color danger;
  final Color dangerSurface;
  final Color dangerBorder;
  final Color dangerText;

  // Warna scene kamera/offline: adegan viewfinder tetap gelap di kedua tema
  // (seperti lensa), nilainya identik agar golden dark tidak berubah.
  final Color scrim;
  final Color viewfinderDeep;
  final Color viewfinderMid;
  final Color viewfinderPanel;
  final Color demoBackground;

  // Aksen status yang tidak ada padanannya di token lama.
  final Color chipAmberSurface;
  final Color chipAmberBorder;
  final Color successText;

  // Alias lama, disejajarkan dengan `KioskColors`.
  Color get yellow => amberBright;
  Color get cyan => amber;
  Color get data => textSecondary;
  Color get checkin => amber;
  Color get checkout => amberDeep;
  Color get red => danger;

  /// Warna amber yang aman untuk teks kecil di atas terang.
  Color get amberText =>
      brightness == KioskBrightness.light ? Color(0xFF92400E) : amber;
}

/// Pengendali tema aplikasi. Dipegang composition root, dibaca widget
/// lewat [KioskTheme].
class KioskThemeController extends ValueNotifier<KioskBrightness> {
  KioskThemeController([super.value = KioskBrightness.dark]);

  void toggle() {
    value = value == KioskBrightness.dark
        ? KioskBrightness.light
        : KioskBrightness.dark;
  }
}

class KioskTheme extends InheritedWidget {
  const KioskTheme({super.key, required this.mode, required super.child});

  final KioskBrightness mode;

  static KioskThemeData of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<KioskTheme>();
    final mode = scope?.mode ?? KioskBrightness.dark;
    return mode == KioskBrightness.light
        ? KioskThemeData.light
        : KioskThemeData.dark;
  }

  static KioskBrightness modeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KioskTheme>()?.mode ??
        KioskBrightness.dark;
  }

  @override
  bool updateShouldNotify(KioskTheme oldWidget) => oldWidget.mode != mode;
}

/// Menyambungkan [KioskThemeController] ke tree agar `KioskTheme.of`
/// bereaksi terhadap pergantian tema.
class KioskThemeScope extends StatelessWidget {
  const KioskThemeScope({
    super.key,
    required this.controller,
    required this.child,
  });

  final KioskThemeController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<KioskBrightness>(
      valueListenable: controller,
      builder: (context, mode, _) => KioskTheme(mode: mode, child: child),
    );
  }
}
