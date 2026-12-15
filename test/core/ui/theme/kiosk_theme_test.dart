import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/theme/design_tokens.dart';
import 'package:rebuild_flutter/core/ui/theme/kiosk_theme.dart';

void main() {
  test('parse theme_mode menerima dark/light dan menolak lainnya', () {
    expect(KioskBrightness.parse('dark'), KioskBrightness.dark);
    expect(KioskBrightness.parse('light'), KioskBrightness.light);
    expect(KioskBrightness.parse(' Light '), KioskBrightness.light);
    expect(() => KioskBrightness.parse('auto'), throwsFormatException);
  });

  test('varian gelap identik dengan KioskPalette', () {
    expect(KioskThemeData.dark.background, KioskPalette.background);
    expect(KioskThemeData.dark.text, KioskPalette.text);
    expect(KioskThemeData.dark.amber, KioskPalette.amber);
  });

  test('varian terang memakai kertas amber, bukan hitam', () {
    expect(KioskThemeData.light.background, const Color(0xFFFFFBEB));
    expect(KioskThemeData.light.surface, const Color(0xFFFFFFFF));
    expect(KioskThemeData.light.text, const Color(0xFF1C1917));
    expect(
      KioskThemeData.light.background.computeLuminance(),
      greaterThan(KioskThemeData.dark.background.computeLuminance()),
    );
  });

  test('teks terang memenuhi kontras 4.5:1 di atas permukaan terang', () {
    double ratio(Color a, Color b) {
      final la = a.computeLuminance() + 0.05;
      final lb = b.computeLuminance() + 0.05;
      return la > lb ? la / lb : lb / la;
    }

    const light = KioskThemeData.light;
    expect(ratio(light.text, light.background), greaterThanOrEqualTo(4.5));
    expect(ratio(light.text, light.surface), greaterThanOrEqualTo(4.5));
    expect(
      ratio(light.textSecondary, light.background),
      greaterThanOrEqualTo(4.5),
    );
    expect(ratio(light.amberText, light.background), greaterThanOrEqualTo(4.5));
  });

  test('controller mulai gelap dan toggle berbalik', () {
    final controller = KioskThemeController();
    expect(controller.value, KioskBrightness.dark);
    controller.toggle();
    expect(controller.value, KioskBrightness.light);
    controller.toggle();
    expect(controller.value, KioskBrightness.dark);
    controller.dispose();
  });

  testWidgets('KioskTheme.of mengikuti mode scope', (tester) async {
    final controller = KioskThemeController();
    addTearDown(controller.dispose);
    Color? seen;
    await tester.pumpWidget(
      KioskThemeScope(
        controller: controller,
        child: Builder(
          builder: (context) {
            seen = KioskTheme.of(context).background;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen, KioskPalette.background);
    controller.toggle();
    await tester.pump();
    expect(seen, const Color(0xFFFFFBEB));
  });
}
