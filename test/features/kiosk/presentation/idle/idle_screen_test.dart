import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/idle/idle_screen.dart';

final DateTime _fixedNow = DateTime(2026, 12, 2, 9, 41);

Widget _host({
  int mediaCount = 1,
  bool ticker = true,
  VoidCallback? onOpenConfig,
  VoidCallback? onSwipeLeft,
  VoidCallback? onSwipeRight,
}) {
  return MaterialApp(
    home: TickerMode(
      enabled: ticker,
      child: IdleScreen(
        mediaCount: mediaCount,
        now: _fixedNow,
        onOpenConfig: onOpenConfig,
        onSwipeLeft: onSwipeLeft,
        onSwipeRight: onSwipeRight,
      ),
    ),
  );
}

Future<void> _pumpKiosk(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(768, 1366));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(_host());
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _swipeHero(WidgetTester tester, Offset offset) async {
  final center = tester.getCenter(find.byKey(const Key('home-video')));
  final gesture = await tester.startGesture(center);
  for (var step = 0; step < 10; step++) {
    await gesture.moveBy(Offset(offset.dx / 10, offset.dy / 10));
    await tester.pump();
  }
  await gesture.up();
  await tester.pump();
}

void main() {
  setUpAll(() {
    PackageInfo.setMockInitialValues(
      appName: 'AREA31 Kiosk',
      packageName: 'id.area31.kiosk',
      version: '2.4.0',
      buildNumber: '8',
      buildSignature: '',
    );
  });

  testWidgets('idle menampilkan elemen utama pada kanvas 768x1366', (
    tester,
  ) async {
    await _pumpKiosk(tester);

    expect(find.byKey(const Key('home-logo')), findsOneWidget);
    expect(find.byKey(const Key('home-video')), findsOneWidget);
    expect(find.byKey(const Key('home-prompt')), findsOneWidget);
    expect(find.byKey(const Key('home-qr')), findsNothing);
    expect(find.byKey(const Key('home-steps')), findsOneWidget);
    expect(find.byKey(const Key('home-scanner-hint')), findsOneWidget);
    expect(find.text('QR SCANNER IS BELOW THE SCREEN'), findsOneWidget);

    final pill = tester.getRect(find.byKey(const Key('home-scanner-hint')));
    expect(pill.height, greaterThanOrEqualTo(40));
    expect(pill.bottom, lessThanOrEqualTo(1366));
  });

  testWidgets('dot slider mengikuti jumlah media', (tester) async {
    await tester.binding.setSurfaceSize(const Size(768, 1366));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_host(mediaCount: 3));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('home-slide-dots')), findsOneWidget);
    expect(find.byKey(const Key('home-slide-dot-2')), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.pumpWidget(_host(mediaCount: 1));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('home-slide-dots')), findsNothing);

    await tester.pumpWidget(_host(mediaCount: 0));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('home-slide-dots')), findsNothing);
  });

  testWidgets('animasi chevron berhenti saat TickerMode nonaktif', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(768, 1366));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_host(ticker: true));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.binding.transientCallbackCount, greaterThan(0));

    await tester.pumpWidget(_host(ticker: false));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });
  testWidgets('tap jam 10x membuka halaman config', (tester) async {
    var opens = 0;
    await tester.binding.setSurfaceSize(const Size(768, 1366));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(onOpenConfig: () => opens++));
    await tester.pump();

    for (var index = 0; index < 10; index++) {
      await tester.tap(find.byKey(const Key('secret-tap-detector')));
    }

    expect(opens, 1);
  });
  testWidgets('geser kiri memilih slide berikutnya', (tester) async {
    var left = 0;
    var right = 0;
    await tester.pumpWidget(
      _host(
        mediaCount: 3,
        onSwipeLeft: () => left++,
        onSwipeRight: () => right++,
      ),
    );
    await tester.pump();

    await _swipeHero(tester, const Offset(-120, 0));

    expect(left, 1);
    expect(right, 0);
  });

  testWidgets('geser kanan memilih slide sebelumnya', (tester) async {
    var right = 0;
    await tester.pumpWidget(_host(mediaCount: 3, onSwipeRight: () => right++));
    await tester.pump();

    await _swipeHero(tester, const Offset(120, 0));

    expect(right, 1);
  });

  testWidgets('geser vertikal dan satu slide diabaikan', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        mediaCount: 3,
        onSwipeLeft: () => calls++,
        onSwipeRight: () => calls++,
      ),
    );
    await tester.pump();
    await _swipeHero(tester, const Offset(0, 120));
    expect(calls, 0);

    await tester.pumpWidget(
      _host(
        mediaCount: 1,
        onSwipeLeft: () => calls++,
        onSwipeRight: () => calls++,
      ),
    );
    await tester.pump();
    await _swipeHero(tester, const Offset(-120, 0));
    expect(calls, 0);
  });
}
