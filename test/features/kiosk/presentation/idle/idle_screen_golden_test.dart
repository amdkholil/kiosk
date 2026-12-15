import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/idle/idle_screen.dart';

Future<void> _loadFonts() async {
  final regular = FontLoader('LiberationSans')
    ..addFont(rootBundle.load('assets/fonts/LiberationSans-Regular.ttf'));
  await regular.load();
  final bold = FontLoader('LiberationSans')
    ..addFont(rootBundle.load('assets/fonts/LiberationSans-Bold.ttf'));
  await bold.load();
}

Widget _host() {
  return MaterialApp(
    home: IdleScreen(mediaCount: 3, now: DateTime(2026, 12, 2, 9, 41), onToggleTheme: () {}),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    PackageInfo.setMockInitialValues(
      appName: 'AREA31 Kiosk',
      packageName: 'id.area31.kiosk',
      version: '2.5.1',
      buildNumber: '10',
      buildSignature: '',
    );
    await _loadFonts();
  });

  testWidgets('golden idle 768', (tester) async {
    await tester.binding.setSurfaceSize(const Size(768, 1366));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_host());
    await tester.pump();
    final context = tester.element(find.byType(IdleScreen));
    await tester.runAsync(() async {
      await precacheImage(const AssetImage('assets/logo_header.png'), context);
      await precacheImage(
        const AssetImage('assets/images/intro_poster.jpg'),
        context,
      );
    });
    await tester.pump(const Duration(milliseconds: 100));

    await expectLater(
      find.byType(IdleScreen),
      matchesGoldenFile('goldens/idle_768.png'),
    );
  });

  testWidgets('golden idle 384', (tester) async {
    await tester.binding.setSurfaceSize(const Size(384, 683));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_host());
    await tester.pump();
    final context = tester.element(find.byType(IdleScreen));
    await tester.runAsync(() async {
      await precacheImage(const AssetImage('assets/logo_header.png'), context);
      await precacheImage(
        const AssetImage('assets/images/intro_poster.jpg'),
        context,
      );
    });
    await tester.pump(const Duration(milliseconds: 100));

    await expectLater(
      find.byType(IdleScreen),
      matchesGoldenFile('goldens/idle_384.png'),
    );
  });
}
