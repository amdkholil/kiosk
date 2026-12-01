import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/domain/checkin/visitor.dart';
import 'package:rebuild_flutter/ui/design/kiosk_canvas.dart';
import 'package:rebuild_flutter/ui/screens/denied_screen.dart';
import 'package:rebuild_flutter/ui/screens/error_screen.dart';
import 'package:rebuild_flutter/ui/screens/idle_screen.dart';
import 'package:rebuild_flutter/ui/screens/success_screen.dart';
import 'package:rebuild_flutter/ui/screens/verify_screen.dart';
import 'package:rebuild_flutter/ui/widgets/hidden_code_input.dart';

void setKioskView(WidgetTester tester, {double width = kioskWidth}) {
  final height = width * (kioskHeight / kioskWidth);
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

VisitorDetail visitor({String status = 'waiting'}) {
  return VisitorDetail.fromJson(<String, dynamic>{
    'nomorvisit': 'V-001',
    'status': status,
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

  testWidgets('aset visual dan media tersedia', (tester) async {
    const paths = <String>[
      'assets/images/logo_welcome4.png',
      'assets/images/qrcode.png',
      'assets/images/guide.png',
      'assets/images/denied_icon.png',
      'assets/images/no_wifi.png',
      'assets/images/checkin.png',
      'assets/images/success.gif',
      'assets/images/intro_poster.jpg',
      'assets/video/intro.mp4',
      'assets/audio/checkin.mp3',
    ];

    for (final path in paths) {
      final data = await rootBundle.load(path);
      expect(data.lengthInBytes, greaterThan(0), reason: path);
    }
  });

  testWidgets('kanvas 768x1366 tampil 1:1', (tester) async {
    setKioskView(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: KioskCanvas(
          child: SizedBox(
            key: Key('surface'),
            width: kioskWidth,
            height: kioskHeight,
          ),
        ),
      ),
    );

    expect(
      tester.getRect(find.byKey(const Key('surface'))),
      const Rect.fromLTWH(0, 0, kioskWidth, kioskHeight),
    );
  });

  testWidgets('kanvas diskalakan pada layar 384x683', (tester) async {
    setKioskView(tester, width: kioskWidth / 2);
    await tester.pumpWidget(
      const MaterialApp(
        home: KioskCanvas(
          child: SizedBox(
            key: Key('surface'),
            width: kioskWidth,
            height: kioskHeight,
          ),
        ),
      ),
    );

    final rect = tester.getRect(find.byKey(const Key('surface')));
    expect(rect.width, closeTo(kioskWidth / 2, 0.5));
    expect(rect.height, closeTo(kioskHeight / 2, 0.5));
  });

  testWidgets('home parity mengikuti koordinat Qt', (tester) async {
    setKioskView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: IdleScreen()),
    );

    expect(
      tester.getRect(find.byKey(const Key('home-logo'))),
      const Rect.fromLTWH(10, 5, 760, 191),
    );
    expect(
      tester.getRect(find.byKey(const Key('home-prompt-box'))),
      const Rect.fromLTWH(20, 390, 731, 831),
    );
    expect(
      tester.getRect(find.byKey(const Key('home-qrcode'))),
      const Rect.fromLTWH(200, 850, 301, 401),
    );
    expect(
      tester.getRect(find.byKey(const Key('home-guide'))),
      const Rect.fromLTWH(540, 900, 131, 131),
    );
    expect(find.text('Please Scan your QRCODE'), findsOneWidget);
    expect(find.byKey(const Key('hidden-code-input')), findsNothing);
  });

  testWidgets('hidden input mengirim kode tanpa tampilan form', (tester) async {
    String? submitted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HiddenCodeInput(
            onSubmit: (code) async {
              submitted = code;
            },
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('hidden-code-input')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('hidden-code-input')),
      'V-1',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(submitted, 'V-1');
  });

  testWidgets('verify parity check-in mengikuti koordinat Qt', (tester) async {
    setKioskView(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: VerifyScreen(
          visitor: visitor(),
          actionLabel: 'Check In',
          onAction: () {},
        ),
      ),
    );

    expect(
      tester.getRect(find.byKey(const Key('verify-camera'))),
      const Rect.fromLTWH(30, 190, 691, 371),
    );
    expect(
      tester.getRect(find.byKey(const Key('verify-info'))),
      const Rect.fromLTWH(20, 590, 711, 391),
    );
    expect(
      tester.getRect(find.byKey(const Key('verify-description-box'))),
      const Rect.fromLTWH(30, 1000, 691, 91),
    );
    expect(
      tester.getRect(find.byKey(const Key('primary-action'))),
      const Rect.fromLTWH(260, 1110, 231, 71),
    );
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('DTP'), findsOneWidget);
    expect(find.text('waiting'), findsOneWidget);
  });

  testWidgets('verify parity check-out memakai tombol lebih lebar',
      (tester) async {
    setKioskView(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: VerifyScreen(
          visitor: visitor(status: 'in'),
          actionLabel: 'Check Out',
          onAction: () {},
        ),
      ),
    );

    expect(
      tester.getRect(find.byKey(const Key('primary-action'))),
      const Rect.fromLTWH(230, 1110, 290, 71),
    );
    expect(find.text('Check Out'), findsOneWidget);
  });

  testWidgets('success parity menampilkan pesan cyan', (tester) async {
    setKioskView(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: SuccessScreen(
          message: 'CheckIn Success. Please continue to your destination.',
          visitor: visitor(),
        ),
      ),
    );

    expect(find.byKey(const Key('success-message')), findsOneWidget);
  });

  testWidgets('denied parity menampilkan ikon dan teks blink',
      (tester) async {
    setKioskView(tester);
    await tester.pumpWidget(
      MaterialApp(home: DeniedScreen(visitor: visitor(status: 'out'))),
    );

    expect(find.byKey(const Key('denied-title')), findsOneWidget);
    expect(find.byKey(const Key('denied-icon')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('denied-title')), findsOneWidget);
  });

  testWidgets('error parity menampilkan pesan dan ikon wifi', (tester) async {
    setKioskView(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: ErrorScreen(message: 'Failed Connect to Server [1001] !'),
      ),
    );

    expect(find.byKey(const Key('error-message')), findsOneWidget);
    expect(find.byKey(const Key('error-icon')), findsOneWidget);
  });
}
