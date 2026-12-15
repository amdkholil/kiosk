import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/theme/kiosk_theme.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/verify/verify_screen.dart';

VisitorDetail _visitor(String status) {
  return VisitorDetail.fromJson(<String, dynamic>{
    'nomorvisit': 'V-2026-0192',
    'status': status,
    'levelone_validation': true,
    'company': 'PT Nusantara Digital',
    'name': 'Budi Santoso',
    'visitfordescription': 'Meeting with Engineering Team',
    'photo_data': 'old-photo',
    'checkin_at': '2026-12-02T08:14:00.000Z',
  });
}

Future<void> _loadFonts() async {
  final regular = FontLoader('LiberationSans')
    ..addFont(rootBundle.load('assets/fonts/LiberationSans-Regular.ttf'));
  await regular.load();
  final bold = FontLoader('LiberationSans')
    ..addFont(rootBundle.load('assets/fonts/LiberationSans-Bold.ttf'));
  await bold.load();
}

Widget _host({required String status, required String label}) {
  return MaterialApp(
    home: KioskTheme(
      mode: KioskBrightness.light,
      child: VerifyScreen(
        visitor: _visitor(status),
        actionLabel: label,
        onAction: () {},
        onCancel: () {},
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.binding.setSurfaceSize(const Size(768, 1366));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(host);
  await tester.pump();
  final context = tester.element(find.byType(VerifyScreen));
  await tester.runAsync(() async {
    await precacheImage(const AssetImage('assets/logo_header.png'), context);
  });
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('golden verify light check-in', (tester) async {
    await _pump(tester, _host(status: 'waiting', label: 'Check In'));
    await expectLater(
      find.byType(VerifyScreen),
      matchesGoldenFile('goldens/verify_light_checkin.png'),
    );
  });

  testWidgets('golden verify light check-out', (tester) async {
    await _pump(tester, _host(status: 'in', label: 'Check Out'));
    await expectLater(
      find.byType(VerifyScreen),
      matchesGoldenFile('goldens/verify_light_checkout.png'),
    );
  });
}
