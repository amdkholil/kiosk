import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/config_store.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/ui/theme/design_tokens.dart';
import 'package:rebuild_flutter/core/ui/widgets/kiosk_card.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/config/config_page.dart';
import 'package:rebuild_flutter/features/updater/data/github_releases_client.dart';
import 'package:rebuild_flutter/features/updater/data/update_downloader.dart';
import 'package:rebuild_flutter/features/updater/data/update_launcher.dart';
import 'package:rebuild_flutter/features/updater/data/updater_service.dart';
import 'package:rebuild_flutter/features/updater/domain/app_version.dart';
import 'package:rebuild_flutter/features/updater/domain/update_status.dart';

AppConfig _config() {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://crm.example.com/',
  });
}

class _FakeStore implements ConfigStore {
  @override
  String get writePath => '/tmp/kiosk_config.json';

  @override
  Map<String, dynamic> loadMap() => <String, dynamic>{};

  @override
  AppConfig load() => _config();

  @override
  Future<void> save(Map<String, dynamic> patch) async {}
}

class _FakeTransport implements HttpTransport {
  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<HttpResponseData> put(
    Uri url, {
    required String body,
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) {
    throw UnimplementedError();
  }
}

class _FakeClient extends GithubReleasesClient {
  _FakeClient(this.release) : super(transport: _FakeTransport(), repo: 'o/r');

  final UpdateRelease? release;

  @override
  Future<UpdateRelease> latest() async {
    final current = release;
    if (current == null) {
      throw UpdateException('tidak ada rilis');
    }
    return current;
  }
}

class _FakeDownloader extends UpdateDownloader {
  _FakeDownloader({required this.file, this.verifyOk = true});

  final File file;
  final bool verifyOk;
  bool downloaded = false;

  @override
  Future<File> download({
    required Uri url,
    required String fileName,
    void Function(int received, int total)? onProgress,
  }) async {
    downloaded = true;
    onProgress?.call(1, 1);
    return file;
  }

  @override
  Future<bool> downloadChecksumAndVerify({
    required Uri checksumUrl,
    required File file,
  }) async {
    return verifyOk;
  }
}

class _FakeLauncher extends UpdateLauncher {
  String? launched;

  _FakeLauncher()
    : super(
        runner: (exe, args, {mode = ProcessStartMode.detached}) async {},
        exiter: (code) => throw StateError('exit($code)'),
      );

  @override
  Future<void> launchAndExit(String installerPath) async {
    launched = installerPath;
  }
}

UpdateRelease _release(String version) {
  return UpdateRelease(
    version: AppVersion.parse(version),
    notes: 'Catatan rilis.',
    installerUrl: Uri.parse('https://example.com/setup.exe'),
    installerSize: 1048576,
    checksumUrl: Uri.parse('https://example.com/setup.exe.sha256'),
  );
}

Widget _host(UpdaterService updater) {
  return MaterialApp(
    home: ConfigPage(
      store: _FakeStore(),
      initialConfig: _config(),
      onClose: () {},
      onRestart: () async {},
      updater: updater,
    ),
  );
}

UpdaterService _service({
  UpdateRelease? release,
  File? file,
  bool verifyOk = true,
  _FakeLauncher? launcher,
}) {
  final target = file ?? File('/tmp/kiosk-setup-test.exe');
  if (!target.existsSync()) {
    target.writeAsBytesSync(<int>[0]);
  }
  return UpdaterService(
    repo: 'o/r',
    client: _FakeClient(release),
    downloader: _FakeDownloader(
      file: target,
      verifyOk: verifyOk,
    ),
    launcher: launcher ?? _FakeLauncher(),
    currentVersionOverride: () async => const AppVersion(2, 5, 1, 10),
    supportedOverride: true,
  );
}

void main() {
  testWidgets('versi terbaru menampilkan status up-to-date', (tester) async {
    await tester.binding.setSurfaceSize(const Size(768, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(_service(release: _release('2.5.1+10'))));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('update-check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update-check')));
    await tester.pump();
    expect(find.textContaining('Sudah versi terbaru'), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byKey(const Key('update-install'))).onPressed,
      isNull,
    );
  });

  testWidgets('versi baru menampilkan install lalu siap', (tester) async {
    await tester.binding.setSurfaceSize(const Size(768, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final launcher = _FakeLauncher();
    await tester.pumpWidget(_host(_service(release: _release('2.6.0'), launcher: launcher)));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('update-check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update-check')));
    await tester.pump();
    expect(find.textContaining('tersedia'), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byKey(const Key('update-install'))).onPressed,
      isNotNull,
    );
    await tester.ensureVisible(find.byKey(const Key('update-install')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update-install')));
    await tester.pumpAndSettle();
    expect(launcher.launched, isNotNull);
    expect(find.textContaining('menjalankan'), findsOneWidget);
  });

  testWidgets('checksum gagal menampilkan error dan tidak install', (tester) async {
    await tester.binding.setSurfaceSize(const Size(768, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final launcher = _FakeLauncher();
    await tester.pumpWidget(
      _host(_service(release: _release('2.6.0'), verifyOk: false, launcher: launcher)),
    );
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('update-check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update-check')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('update-install')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update-install')));
    // I/O asli (hapus file) tidak ditunggu pumpAndSettle: poll sampai muncul.
    for (var i = 0;
        i < 20 && find.textContaining('Checksum tidak cocok').evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Checksum tidak cocok'), findsOneWidget);
    expect(launcher.launched, isNull);
  });

  testWidgets('jarak antar kartu Basic, Diagnostik, dan Update konsisten', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(768, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(_service()));
    await tester.pump();

    final cards = find.byType(KioskCard);
    expect(cards, findsNWidgets(3));
    for (var i = 0; i < 2; i++) {
      final gap =
          tester.getTopLeft(cards.at(i + 1)).dy -
          tester.getBottomLeft(cards.at(i)).dy;
      expect(gap, KioskSpacing.lg);
    }
  });
}
