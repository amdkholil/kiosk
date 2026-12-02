import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_action.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/modals/kiosk_status_modals.dart';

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

Widget _host(Widget modal) {
  return MaterialApp(
    home: Scaffold(
      backgroundColor: const Color(0xFF0E0C09),
      body: Center(child: SizedBox(width: 768, child: modal)),
    ),
  );
}

void main() {
  testWidgets('loading menampilkan proses yang berjalan', (tester) async {
    await tester.pumpWidget(
      _host(
        const LoadingModal(
          title: 'Verifying your pass',
          message: 'Fetching visitor details from the server.',
        ),
      ),
    );

    expect(find.text('Verifying your pass'), findsOneWidget);
    expect(find.text('PLEASE WAIT'), findsOneWidget);
    expect(find.text('This only takes a moment'), findsOneWidget);
  });

  testWidgets('sukses menampilkan nama, visit id, dan waktu', (tester) async {
    await tester.pumpWidget(
      _host(
        SuccessModal(
          visitor: _visitor(),
          action: KioskAction.checkin,
          timeLabel: '09:41',
        ),
      ),
    );

    expect(find.text('CHECK-IN COMPLETE'), findsOneWidget);
    expect(find.text('Welcome, Budi Santoso'), findsOneWidget);
    expect(find.text('V-2026-0192'), findsOneWidget);
    expect(find.text('09:41'), findsOneWidget);
  });

  testWidgets('denied menampilkan alasan tanpa animasi berkedip',
      (tester) async {
    await tester.pumpWidget(
      _host(
        DeniedModal(
          visitor: _visitor(status: 'out'),
          onDismiss: () {},
        ),
      ),
    );

    expect(find.text('ACCESS DENIED'), findsOneWidget);
    expect(find.text('Your visit is already closed'), findsOneWidget);
    expect(find.text('STATUS · OUT'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('error jaringan menampilkan judul, pesan, dan kode',
      (tester) async {
    await tester.pumpWidget(
      _host(
        ErrorModal(
          message: 'Failed Connect to Server [1001] !',
          onRetry: () {},
          onDismiss: () {},
        ),
      ),
    );

    expect(find.text('SYSTEM ERROR'), findsOneWidget);
    expect(find.text("We couldn't reach the server"), findsOneWidget);
    expect(find.text('ERR_NETWORK'), findsOneWidget);
  });

  testWidgets('error konfigurasi memakai kode config', (tester) async {
    await tester.pumpWidget(
      _host(
        ErrorModal(
          message: 'Invalid Configuration !',
          onRetry: () {},
          onDismiss: () {},
        ),
      ),
    );

    expect(find.text('Configuration problem'), findsOneWidget);
    expect(find.text('ERR_CONFIG'), findsOneWidget);
  });

  testWidgets('tombol modal memanggil aksi', (tester) async {
    var retries = 0;
    var dismisses = 0;
    await tester.pumpWidget(
      _host(
        ErrorModal(
          message: 'Unexpected error',
          onRetry: () => retries++,
          onDismiss: () => dismisses++,
        ),
      ),
    );

    await tester.tap(find.text('Try again'));
    await tester.tap(find.text('Back to home'));
    expect(retries, 1);
    expect(dismisses, 1);
  });
}
