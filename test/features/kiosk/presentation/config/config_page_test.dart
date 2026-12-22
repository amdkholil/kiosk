import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/config_store.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/config/config_page.dart';

AppConfig _config() {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://old.example.com/',
    'username': 'user',
    'password': 'secret',
  });
}

class FakeConfigStore implements ConfigStore {
  FakeConfigStore({this.fail = false});

  final bool fail;
  Map<String, dynamic>? saved;

  @override
  String get writePath => '/tmp/kiosk_config.json';

  @override
  Map<String, dynamic> loadMap() => <String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://old.example.com/',
  };

  @override
  AppConfig load() => AppConfig.fromJson(loadMap());

  @override
  Future<void> save(Map<String, dynamic> patch) async {
    if (fail) {
      throw ConfigException('gagal validasi');
    }
    saved = patch;
  }
}

Widget _host({
  required ConfigStore store,
  required VoidCallback onClose,
  required Future<void> Function() onRestart,
  Future<void> Function()? onOpenLog,
}) {
  return MaterialApp(
    home: ConfigPage(
      store: store,
      initialConfig: _config(),
      onClose: onClose,
      onRestart: onRestart,
      onOpenLog: onOpenLog,
    ),
  );
}

void main() {
  testWidgets('menampilkan field config dan menyembunyikan password', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(store: FakeConfigStore(), onClose: () {}, onRestart: () async {}),
    );

    expect(find.byKey(const Key('config-crm_base_url')), findsOneWidget);
    expect(find.byKey(const Key('config-scanner_port')), findsOneWidget);
    expect(find.byKey(const Key('config-password')), findsOneWidget);
    expect(find.byKey(const Key('config-request_timeout_ms')), findsNothing);
    expect(find.byKey(const Key('config-pass_ratio')), findsNothing);
    expect(find.byKey(const Key('config-title_bar_visible')), findsOneWidget);
    expect(find.byKey(const Key('config-face_overlay_enabled')), findsOneWidget);
    expect(find.byKey(const Key('config-open-log')), findsOneWidget);
    expect(find.text('Buka File Log'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('config-password')))
          .obscureText,
      isTrue,
    );

    await tester.tap(find.byKey(const Key('config-password-reveal')));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('config-password')))
          .obscureText,
      isFalse,
    );
  });

  testWidgets('simpan menyimpan patch dan mengaktifkan restart', (
    tester,
  ) async {
    final store = FakeConfigStore();
    var restarts = 0;
    await tester.pumpWidget(
      _host(
        store: store,
        onClose: () {},
        onRestart: () async {
          restarts++;
        },
      ),
    );

    await tester.tap(find.byKey(const Key('config-save')));
    await tester.pumpAndSettle();

    expect(store.saved, isNotNull);
    expect(store.saved!['crm_base_url'], 'https://old.example.com/');
    expect(store.saved!['title_bar_visible'], isFalse);
    expect(find.byKey(const Key('config-saved')), findsOneWidget);
    expect(restarts, 0);

    await tester.tap(find.byKey(const Key('config-restart')));
    await tester.pumpAndSettle();
    expect(restarts, 1);
  });

  testWidgets('error simpan ditampilkan', (tester) async {
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(fail: true),
        onClose: () {},
        onRestart: () async {},
      ),
    );

    await tester.tap(find.byKey(const Key('config-save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('config-error')), findsOneWidget);
    expect(find.textContaining('gagal validasi'), findsOneWidget);
  });

  testWidgets('tombol buka file log memanggil callback', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(),
        onClose: () {},
        onRestart: () async {},
        onOpenLog: () async => opened++,
      ),
    );

    final button = find.byKey(const Key('config-open-log'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(opened, 1);
  });

  testWidgets('error membuka file log ditampilkan', (tester) async {
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(),
        onClose: () {},
        onRestart: () async {},
        onOpenLog: () async => throw StateError('tidak ada aplikasi'),
      ),
    );

    final button = find.byKey(const Key('config-open-log'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('config-error')), findsOneWidget);
    expect(find.textContaining('Gagal membuka file log'), findsOneWidget);
  });

  testWidgets('tombol kembali memanggil onClose', (tester) async {
    var closes = 0;
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(),
        onClose: () => closes++,
        onRestart: () async {},
      ),
    );

    await tester.tap(find.text('Kembali'));
    await tester.pump();
    expect(closes, 1);
  });
}
