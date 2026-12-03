import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/verify/verify_screen.dart';

VisitorDetail _visitor({String status = 'waiting'}) {
  return VisitorDetail.fromJson(<String, dynamic>{
    'nomorvisit': 'V-2026-0192',
    'status': status,
    'levelone_validation': true,
    'company': 'PT Nusantara Digital',
    'name': 'Budi Santoso',
    'visitfordescription': 'Meeting with Engineering Team',
  });
}

Widget _host({
  String status = 'waiting',
  String actionLabel = 'Check In',
  bool cameraReady = false,
  Widget? preview,
  VoidCallback? onCancel,
  bool hideAction = false,
}) {
  return MaterialApp(
    home: VerifyScreen(
      visitor: _visitor(status: status),
      actionLabel: actionLabel,
      onAction: () {},
      cameraReady: cameraReady,
      cameraPreview: preview,
      onCancel: onCancel,
      hideAction: hideAction,
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.binding.setSurfaceSize(const Size(768, 1366));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(host);
  await tester.pump();
}

void main() {
  testWidgets('check-in menampilkan detail pengunjung dan CTA Check In', (
    tester,
  ) async {
    await _pump(tester, _host());

    expect(find.byKey(const Key('verify-logo')), findsOneWidget);
    expect(find.byKey(const Key('verify-camera')), findsOneWidget);
    expect(find.byKey(const Key('verify-face-guide')), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('PT Nusantara Digital'), findsOneWidget);
    expect(find.text('WAITING'), findsOneWidget);
    expect(find.byKey(const Key('verify-visit-id')), findsOneWidget);
    expect(find.byKey(const Key('verify-description')), findsOneWidget);
    expect(find.text('Check In'), findsOneWidget);

    final button = tester.getSize(find.byKey(const Key('primary-action')));
    expect(button.height, greaterThanOrEqualTo(56));
    expect(button.height, 88);
  });

  testWidgets('check-out memakai label dan status checked in', (tester) async {
    await _pump(tester, _host(status: 'in', actionLabel: 'Check Out'));

    expect(find.text('Check Out'), findsOneWidget);
    expect(find.text('CHECKED IN'), findsOneWidget);
    expect(find.text('CHECK-OUT'), findsOneWidget);
  });

  testWidgets('kamera belum siap tetap menampilkan panduan oval', (
    tester,
  ) async {
    await _pump(tester, _host(cameraReady: false));

    expect(find.byKey(const Key('verify-face-guide')), findsOneWidget);
    expect(find.text('Camera not ready'), findsOneWidget);
  });

  testWidgets('kamera siap menampilkan preview dan instruksi wajah', (
    tester,
  ) async {
    await _pump(
      tester,
      _host(cameraReady: true, preview: const ColoredBox(color: Colors.teal)),
    );

    expect(find.text('Center your face in the oval'), findsOneWidget);
    expect(find.text('Camera not ready'), findsNothing);
  });
  testWidgets('Cancel tampil, berukuran 56, dan memanggil callback', (
    tester,
  ) async {
    var cancels = 0;
    await _pump(tester, _host(onCancel: () => cancels++));

    final cancel = find.byKey(const Key('cancel-action'));
    expect(cancel, findsOneWidget);
    expect(tester.getSize(cancel).height, 56);
    expect(tester.getSize(cancel).width, 240);

    await tester.tap(cancel);
    expect(cancels, 1);
  });

  testWidgets('Cancel tersembunyi saat aksi utama disembunyikan', (
    tester,
  ) async {
    await _pump(tester, _host(onCancel: () {}, hideAction: true));

    expect(find.byKey(const Key('cancel-action')), findsNothing);
    expect(find.byKey(const Key('primary-action')), findsNothing);
  });
}
