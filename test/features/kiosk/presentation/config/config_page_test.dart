import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/config_store.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_frame.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_service.dart';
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

class _FakeCamera implements CameraService {
  final ChangeNotifier _notifier = ChangeNotifier();
  bool ready = true;
  bool previewing = false;
  bool failActivate = false;
  String? error;
  int activateCalls = 0;
  int deactivateCalls = 0;

  @override
  Listenable get listenable => _notifier;

  @override
  bool get isReady => ready;

  @override
  bool get isPreviewing => ready && previewing;

  @override
  String? get errorMessage => error;

  @override
  Future<void> activatePreview() async {
    activateCalls++;
    if (failActivate) {
      previewing = false;
      error = 'Kamera error uji';
      _notifier.notifyListeners();
      return;
    }
    previewing = true;
    error = null;
    _notifier.notifyListeners();
  }

  @override
  Future<void> deactivatePreview() async {
    deactivateCalls++;
    previewing = false;
    _notifier.notifyListeners();
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {
    _notifier.dispose();
  }

  @override
  CameraLiveFrame? latestFrame() => null;

  @override
  Widget buildPreview() =>
      const ColoredBox(key: Key('fake-camera-preview'), color: Colors.black);

  @override
  Future<CameraCapture> capture({bool includeGray = true}) async {
    throw UnimplementedError();
  }
}

Widget _host({
  required ConfigStore store,
  required VoidCallback onClose,
  required Future<void> Function() onRestart,
  Future<void> Function()? onOpenLog,
  CrmConnectionTester? connectionTester,
  CameraService? cameraService,
  Future<void> Function()? onCameraRetry,
  ValueChanged<bool>? onCameraPreviewChanged,
}) {
  return MaterialApp(
    home: ConfigPage(
      store: store,
      initialConfig: _config(),
      onClose: onClose,
      onRestart: onRestart,
      onOpenLog: onOpenLog,
      connectionTester: connectionTester,
      cameraService: cameraService,
      onCameraRetry: onCameraRetry,
      onCameraPreviewChanged: onCameraPreviewChanged,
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
    expect(find.byKey(const Key('config-camera_mirror')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('section-kamera')),
        matching: find.byKey(const Key('config-camera_index')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('section-basic')),
        matching: find.byKey(const Key('config-camera_index')),
      ),
      findsNothing,
    );
    expect(find.byKey(const Key('config-preview-camera')), findsNothing);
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

  testWidgets('switch camera_mirror tersimpan true', (tester) async {
    final store = FakeConfigStore();
    await tester.pumpWidget(
      _host(store: store, onClose: () {}, onRestart: () async {}),
    );

    final sw = find.byKey(const Key('config-camera_mirror'));
    await tester.ensureVisible(sw);
    await tester.tap(sw);
    await tester.pump();
    await tester.tap(find.byKey(const Key('config-save')));
    await tester.pumpAndSettle();

    expect(store.saved, isNotNull);
    expect(store.saved!['camera_mirror'], isTrue);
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

  testWidgets('tombol Preview Kamera membuka modal dan mengaktifkan stream', (
    tester,
  ) async {
    final camera = _FakeCamera();
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(),
        onClose: () {},
        onRestart: () async {},
        cameraService: camera,
      ),
    );

    final button = find.byKey(const Key('config-preview-camera'));
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(camera.activateCalls, 1);
    expect(find.byKey(const Key('camera-preview-dialog')), findsOneWidget);
    expect(find.byKey(const Key('fake-camera-preview')), findsOneWidget);
    expect(find.text('Kamera siap.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('camera-preview-close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('camera-preview-dialog')), findsNothing);
    expect(camera.deactivateCalls, greaterThanOrEqualTo(1));
    expect(camera.isPreviewing, isFalse);
  });

  testWidgets('modal Preview Kamera menampilkan error dan tombol Coba Lagi', (
    tester,
  ) async {
    final camera = _FakeCamera()..failActivate = true;
    var retries = 0;
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(),
        onClose: () {},
        onRestart: () async {},
        cameraService: camera,
        onCameraRetry: () async {
          retries++;
          camera.failActivate = false;
          await camera.activatePreview();
        },
      ),
    );

    final button = find.byKey(const Key('config-preview-camera'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('camera-preview-error')), findsOneWidget);
    expect(find.byKey(const Key('camera-preview-retry')), findsOneWidget);

    final retryButton = find.byKey(const Key('camera-preview-retry'));
    await tester.ensureVisible(retryButton);
    await tester.tap(retryButton);
    await tester.pumpAndSettle();

    expect(retries, 1);
    expect(find.byKey(const Key('fake-camera-preview')), findsOneWidget);
    expect(find.byKey(const Key('camera-preview-error')), findsNothing);

    await tester.tap(find.byKey(const Key('camera-preview-close')));
    await tester.pumpAndSettle();
  });

  testWidgets('modal Preview Kamera memakai callback demand bila tersedia', (
    tester,
  ) async {
    final camera = _FakeCamera();
    final events = <bool>[];
    await tester.pumpWidget(
      _host(
        store: FakeConfigStore(),
        onClose: () {},
        onRestart: () async {},
        cameraService: camera,
        onCameraPreviewChanged: (active) {
          events.add(active);
          if (active) {
            unawaited(camera.activatePreview());
          } else {
            unawaited(camera.deactivatePreview());
          }
        },
      ),
    );

    final button = find.byKey(const Key('config-preview-camera'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(events, <bool>[true]);
    expect(camera.isPreviewing, isTrue);
    expect(camera.activateCalls, 1);
    expect(find.byKey(const Key('fake-camera-preview')), findsOneWidget);

    await tester.tap(find.byKey(const Key('camera-preview-close')));
    await tester.pumpAndSettle();

    expect(events, <bool>[true, false]);
    expect(camera.isPreviewing, isFalse);
    expect(find.byKey(const Key('camera-preview-dialog')), findsNothing);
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
