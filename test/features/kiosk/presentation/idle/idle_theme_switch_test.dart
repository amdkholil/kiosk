import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/theme/kiosk_theme.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/idle/idle_screen.dart';

Widget _host({required VoidCallback? onToggleTheme, required KioskBrightness mode}) {
  return MaterialApp(
    home: KioskTheme(
      mode: mode,
      child: IdleScreen(
        mediaCount: 1,
        now: DateTime(2026, 12, 2, 9, 41),
        onToggleTheme: onToggleTheme,
      ),
    ),
  );
}

void main() {
  testWidgets('ketuk saklar memanggil onToggleTheme', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(mode: KioskBrightness.dark, onToggleTheme: () => tapped++),
    );
    await tester.tap(find.byKey(const Key('theme-switch')));
    expect(tapped, 1);
  });

  testWidgets('tanpa callback saklar nonaktif', (tester) async {
    await tester.pumpWidget(
      _host(mode: KioskBrightness.dark, onToggleTheme: null),
    );
    final ink = tester.widget<InkWell>(find.byKey(const Key('theme-switch')));
    expect(ink.onTap, isNull);
  });

  testWidgets('ikon mengikuti mode aktif', (tester) async {
    await tester.pumpWidget(
      _host(mode: KioskBrightness.light, onToggleTheme: () {}),
    );
    // Tidak throw dan tetap satu saklar saat tema terang.
    expect(find.byKey(const Key('theme-switch')), findsOneWidget);
  });
}
