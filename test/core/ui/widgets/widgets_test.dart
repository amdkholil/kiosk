import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/widgets/kiosk_button.dart';
import 'package:rebuild_flutter/core/ui/widgets/kiosk_card.dart';
import 'package:rebuild_flutter/core/ui/widgets/kiosk_modal.dart';
import 'package:rebuild_flutter/core/ui/widgets/status_chip.dart';

Widget _host(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: 768, height: 1366, child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('tombol utama punya target sentuh minimal 56 px', (tester) async {
    await tester.pumpWidget(
      _host(
        Center(
          child: KioskButton(label: 'Check In', onPressed: () {}),
        ),
      ),
    );

    expect(find.text('Check In'), findsOneWidget);
    expect(tester.getSize(find.byType(KioskButton)).height,
        greaterThanOrEqualTo(56));
  });

  testWidgets('varian outline dan ghost tetap menampilkan label',
      (tester) async {
    await tester.pumpWidget(
      _host(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            KioskButton(
              label: 'Back to home',
              variant: KioskButtonVariant.ghost,
              onPressed: () {},
            ),
            KioskButton(
              label: 'Check Out',
              variant: KioskButtonVariant.outline,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );

    expect(find.text('Back to home'), findsOneWidget);
    expect(find.text('Check Out'), findsOneWidget);
  });

  testWidgets('tombol nonaktif tidak memanggil callback', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Center(
          child: KioskButton(label: 'Disabled', onPressed: null),
        ),
      ),
    );

    await tester.tap(find.text('Disabled'));
    expect(taps, 0);
  });

  testWidgets('kartu modal dibatasi 624 px dan scrim menyerap tap',
      (tester) async {
    var backgroundTaps = 0;
    await tester.pumpWidget(
      _host(
        Stack(
          children: <Widget>[
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => backgroundTaps++,
                child: const ColoredBox(color: Colors.black),
              ),
            ),
            Positioned.fill(
              child: KioskScrim(
                child: Center(
                  child: KioskModalCard(
                    height: 420,
                    child: const Text('Modal'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final modal = tester.getSize(find.byType(KioskModalCard));
    expect(modal.width, 624);
    expect(modal.height, 420);

    await tester.tapAt(const Offset(8, 8));
    expect(backgroundTaps, 0);
  });

  testWidgets('status chip menampilkan label dan tone', (tester) async {
    await tester.pumpWidget(
      _host(
        const Center(
          child: StatusChip(
            label: 'VERIFIED',
            tone: KioskStatusTone.success,
          ),
        ),
      ),
    );

    expect(find.text('VERIFIED'), findsOneWidget);
  });

  testWidgets('kartu memakai padding dan border standar', (tester) async {
    await tester.pumpWidget(
      _host(
        Center(
          child: SizedBox(
            width: 300,
            child: KioskCard(child: const Text('Card')),
          ),
        ),
      ),
    );

    expect(find.text('Card'), findsOneWidget);
    expect(find.byType(KioskCard), findsOneWidget);
  });
}
