import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/domain/checkin/visitor.dart';
import 'package:rebuild_flutter/ui/design/kiosk_canvas.dart';
import 'package:rebuild_flutter/ui/screens/denied_screen.dart';
import 'package:rebuild_flutter/ui/screens/error_screen.dart';
import 'package:rebuild_flutter/ui/screens/idle_screen.dart';
import 'package:rebuild_flutter/ui/screens/verify_screen.dart';

const _assets = <String>[
  'assets/images/logo_welcome4.png',
  'assets/images/qrcode.png',
  'assets/images/guide.png',
  'assets/images/denied_icon.png',
  'assets/images/no_wifi.png',
  'assets/images/checkin.png',
  'assets/images/intro_poster.jpg',
];

void setView(WidgetTester tester, {double width = kioskWidth}) {
  tester.view.physicalSize = Size(width, width * (kioskHeight / kioskWidth));
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> pumpGolden(
  WidgetTester tester,
  Widget screen, {
  Duration settle = const Duration(milliseconds: 100),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RepaintBoundary(
        key: const Key('golden'),
        child: screen,
      ),
    ),
  );
  await tester.runAsync(() async {
    final context = tester.element(find.byType(MaterialApp));
    for (final asset in _assets) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pump();
  await tester.pump(settle);
}

VisitorDetail visitor() {
  return VisitorDetail.fromJson(<String, dynamic>{
    'nomorvisit': 'V-001',
    'status': 'waiting',
    'levelone_validation': true,
    'company': 'DTP',
    'name': 'Budi Santoso',
    'visitfordescription': 'Meeting lantai 2',
  });
}

Future<void> loadKioskFonts() async {
  final loader = FontLoader('LiberationSans')
    ..addFont(rootBundle.load('assets/fonts/LiberationSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/LiberationSans-Bold.ttf'));
  await loader.load();
}

void main() {
  setUpAll(loadKioskFonts);

  testWidgets('golden kanvas 768', (tester) async {
    setView(tester);
    await pumpGolden(
      tester,
      const KioskCanvas(
        child: ColoredBox(
          color: Color(0xFF00BFFF),
          child: Center(
            child: Text(
              '768x1366',
              style: TextStyle(fontSize: 48, color: Colors.white),
            ),
          ),
        ),
      ),
    );
    await expectLater(
      find.byKey(const Key('golden')),
      matchesGoldenFile('goldens/canvas_768.png'),
    );
  });

  testWidgets('golden kanvas 384', (tester) async {
    setView(tester, width: kioskWidth / 2);
    await pumpGolden(
      tester,
      const KioskCanvas(
        child: ColoredBox(
          color: Color(0xFF00BFFF),
          child: Center(
            child: Text(
              '768x1366',
              style: TextStyle(fontSize: 48, color: Colors.white),
            ),
          ),
        ),
      ),
    );
    await expectLater(
      find.byKey(const Key('golden')),
      matchesGoldenFile('goldens/canvas_384.png'),
    );
  });

  testWidgets('golden home', (tester) async {
    setView(tester);
    await pumpGolden(
      tester,
      const IdleScreen(),
    );
    await expectLater(
      find.byKey(const Key('golden')),
      matchesGoldenFile('goldens/home.png'),
    );
  });

  testWidgets('golden verify', (tester) async {
    setView(tester);
    await pumpGolden(
      tester,
      VerifyScreen(
        visitor: visitor(),
        actionLabel: 'Check In',
        onAction: () {},
      ),
    );
    await expectLater(
      find.byKey(const Key('golden')),
      matchesGoldenFile('goldens/verify.png'),
    );
  });

  testWidgets('golden denied', (tester) async {
    setView(tester);
    await pumpGolden(
      tester,
      DeniedScreen(visitor: visitor()),
    );
    await expectLater(
      find.byKey(const Key('golden')),
      matchesGoldenFile('goldens/denied.png'),
    );
  });

  testWidgets('golden error', (tester) async {
    setView(tester);
    await pumpGolden(
      tester,
      const ErrorScreen(message: 'Failed Connect to Server [1001] !'),
    );
    await expectLater(
      find.byKey(const Key('golden')),
      matchesGoldenFile('goldens/error.png'),
    );
  });
}
