import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/canvas/kiosk_canvas.dart';

Future<void> _pump(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    const MaterialApp(
      home: KioskCanvas(
        child: ColoredBox(
          key: Key('canvas-child'),
          color: Colors.black,
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('kanvas upscale mengisi layar 1200x1920', (tester) async {
    await _pump(tester, const Size(1200, 1920));

    final rect = tester.getRect(find.byKey(const Key('canvas-child')));
    expect(rect.width, closeTo(1080, 1));
    expect(rect.height, closeTo(1920, 1));
    expect(rect.left, closeTo(60, 1));
    expect(rect.top, closeTo(0, 1));
  });

  testWidgets('kanvas downscale tetap pas di 384x683', (tester) async {
    await _pump(tester, const Size(384, 683));

    final rect = tester.getRect(find.byKey(const Key('canvas-child')));
    expect(rect.width, closeTo(384, 1));
    expect(rect.height, closeTo(683, 1));
  });
}
