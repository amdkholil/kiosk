import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/widgets/secret_tap_detector.dart';

void main() {
  testWidgets('membuka setelah 10 tap dalam jeda 400ms', (tester) async {
    var now = DateTime(2026, 12, 8, 10);
    var unlocks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SecretTapDetector(
          now: () => now,
          onUnlock: () => unlocks++,
          child: const SizedBox(width: 200, height: 200),
        ),
      ),
    );

    for (var index = 0; index < 9; index++) {
      now = now.add(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('secret-tap-detector')));
    }
    expect(unlocks, 0);

    now = now.add(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('secret-tap-detector')));
    expect(unlocks, 1);
  });

  testWidgets('jeda lebih dari 400ms mengulang hitungan', (tester) async {
    var now = DateTime(2026, 12, 8, 10);
    var unlocks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SecretTapDetector(
          now: () => now,
          onUnlock: () => unlocks++,
          child: const SizedBox(width: 200, height: 200),
        ),
      ),
    );

    for (var index = 0; index < 5; index++) {
      now = now.add(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('secret-tap-detector')));
    }
    now = now.add(const Duration(milliseconds: 500));
    for (var index = 0; index < 5; index++) {
      now = now.add(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('secret-tap-detector')));
    }

    expect(unlocks, 0);
  });
}
