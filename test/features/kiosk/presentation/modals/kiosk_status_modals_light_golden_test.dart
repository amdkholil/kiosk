import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/theme/kiosk_theme.dart';
import 'package:rebuild_flutter/core/ui/widgets/kiosk_modal.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_action.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/modals/kiosk_status_modals.dart';

VisitorDetail _visitor(String status) {
  return VisitorDetail.fromJson(<String, dynamic>{
    'nomorvisit': 'V-2026-0192',
    'status': status,
    'levelone_validation': true,
    'company': 'PT Nusantara Digital',
    'name': 'Budi Santoso',
    'visitfordescription': 'Meeting with Engineering Team',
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

Widget _host(Widget modal) {
  return MaterialApp(
    home: KioskTheme(
      mode: KioskBrightness.light,
      child: Builder(
        builder: (context) => Material(
          color: KioskTheme.of(context).background,
          child: SizedBox(
            key: const Key('modal-preview'),
            width: 768,
            height: 1366,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ColoredBox(color: KioskTheme.of(context).background),
                KioskScrim(child: Center(child: modal)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget modal) async {
  await tester.binding.setSurfaceSize(const Size(768, 1366));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(_host(modal));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('golden modal light loading', (tester) async {
    await _pump(
      tester,
      const LoadingModal(
        title: 'Verifying your pass',
        message: 'Fetching visitor details from the server.',
      ),
    );
    await expectLater(
      find.byKey(const Key('modal-preview')),
      matchesGoldenFile('goldens/modal_light_loading.png'),
    );
  });

  testWidgets('golden modal light success', (tester) async {
    await _pump(
      tester,
      SuccessModal(
        visitor: _visitor('waiting'),
        action: KioskAction.checkin,
        timeLabel: '09:41 · 2 Dec 2026',
      ),
    );
    await expectLater(
      find.byKey(const Key('modal-preview')),
      matchesGoldenFile('goldens/modal_light_success.png'),
    );
  });

  testWidgets('golden modal light denied', (tester) async {
    await _pump(
      tester,
      DeniedModal(visitor: _visitor('out'), onDismiss: () {}),
    );
    await expectLater(
      find.byKey(const Key('modal-preview')),
      matchesGoldenFile('goldens/modal_light_denied.png'),
    );
  });

  testWidgets('golden modal light error', (tester) async {
    await _pump(
      tester,
      ErrorModal(
        message: 'Failed Connect to Server [1001] !',
        onRetry: () {},
        onDismiss: () {},
      ),
    );
    await expectLater(
      find.byKey(const Key('modal-preview')),
      matchesGoldenFile('goldens/modal_light_error.png'),
    );
  });
}
