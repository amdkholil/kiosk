import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/config_store.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/connection_tester.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';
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

class _FakeTransport implements HttpTransport {
  _FakeTransport(this.statusCode);

  final int statusCode;
  Uri? lastUrl;
  String? lastAuth;

  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async {
    lastUrl = url;
    lastAuth = basicAuth;
    return HttpResponseData(statusCode: statusCode, body: '{}');
  }

  @override
  Future<HttpResponseData> put(
    Uri url, {
    required String body,
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async {
    throw UnimplementedError();
  }
}

Widget _host({
  required ConfigStore store,
  required VoidCallback onClose,
  required Future<void> Function() onRestart,
  Future<void> Function()? onOpenLog,
  CrmConnectionTester? connectionTester,
}) {
  return MaterialApp(
    home: ConfigPage(
      store: store,
      initialConfig: _config(),
      onClose: onClose,
      onRestart: onRestart,
      onOpenLog: onOpenLog,
      connectionTester: connectionTester,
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
    expect(find.byKey(const Key('config-tls_skip_verify')), findsOneWidget);
    expect(find.byKey(const Key('config-open-log')), findsOneWidget);
    expect(find.byKey(const Key('config-test-connection')), findsOneWidget);
    expect(find.text('Tes Koneksi'), findsOneWidget);
    expect(find.text('Buka File Log'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('config-password-reveal')))
          .tooltip,
      'Tampilkan password',
    );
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
    expect(store.saved!['tls_skip_verify'], isFalse);
    expect(find.byKey(const Key('config-saved')), findsOneWidget);
    expect(restarts, 0);

    await tester.tap(find.byKey(const Key('config-restart')));
    await tester.pumpAndSettle();
    expect(restarts, 1);
  });

  testWidgets('switch tls_skip_verify tersimpan true', (tester) async {
    final store = FakeConfigStore();
    await tester.pumpWidget(
      _host(store: store, onClose: () {}, onRestart: () async {}),
    );

    final sw = find.byKey(const Key('config-tls_skip_verify'));
    await tester.ensureVisible(sw);
    await tester.tap(sw);
    await tester.pump();
    await tester.tap(find.byKey(const Key('config-save')));
    await tester.pumpAndSettle();

    expect(store.saved, isNotNull);
    expect(store.saved!['tls_skip_verify'], isTrue);
  });

  testWidgets('validasi field menampilkan error inline dan tidak menyimpan', (
    tester,
  ) async {
    final store = FakeConfigStore();
    await tester.pumpWidget(
      _host(store: store, onClose: () {}, onRestart: () async {}),
    );

    await tester.enterText(
      find.byKey(const Key('config-crm_base_url')),
      'bukan-url',
    );
    await tester.tap(find.byKey(const Key('config-save')));
    await tester.pumpAndSettle();

    expect(store.saved, isNull);
    expect(find.byKey(const Key('config-crm_base_url-error')), findsOneWidget);
    expect(find.byKey(const Key('config-error')), findsOneWidget);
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

  testWidgets('tombol Test memakai isi form dan menampilkan hasil berhasil', (
    tester,
  ) async {
    final transport = _FakeTransport(200);
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(),
        onClose: () {},
        onRestart: () async {},
        connectionTester: CrmConnectionTester(transport: transport),
      ),
    );

    final button = find.byKey(const Key('config-test-connection'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(
      transport.lastUrl.toString(),
      'https://old.example.com/api/kiosk/carousel',
    );
    expect(transport.lastAuth, 'user:secret');
    expect(find.byKey(const Key('config-test-result')), findsOneWidget);
    expect(find.textContaining('login berhasil'), findsOneWidget);
  });

  testWidgets('tombol Test menampilkan login gagal saat HTTP 401', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(),
        onClose: () {},
        onRestart: () async {},
        connectionTester: CrmConnectionTester(transport: _FakeTransport(401)),
      ),
    );

    final button = find.byKey(const Key('config-test-connection'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('config-test-result')), findsOneWidget);
    expect(find.textContaining('Login gagal'), findsOneWidget);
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
