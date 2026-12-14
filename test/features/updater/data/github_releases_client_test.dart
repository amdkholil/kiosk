import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';
import 'package:rebuild_flutter/features/updater/data/github_releases_client.dart';
import 'package:rebuild_flutter/features/updater/domain/app_version.dart';

class FakeTransport implements HttpTransport {
  FakeTransport({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
  Object? error;

  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async {
    final failure = error;
    if (failure is TransportException) {
      throw failure;
    }
    return HttpResponseData(statusCode: statusCode, body: body);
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

String releaseJson({
  String tag = 'v2.6.0',
  bool withExe = true,
  bool withSha = true,
}) {
  final assets = <Map<String, Object?>>[];
  if (withExe) {
    assets.add(<String, Object?>{
      'name': 'AREA31-Kiosk-Setup-2.6.0.exe',
      'browser_download_url':
          'https://github.com/o/r/releases/download/v2.6.0/setup.exe',
      'size': 123456,
    });
  }
  if (withSha) {
    assets.add(<String, Object?>{
      'name': 'AREA31-Kiosk-Setup-2.6.0.exe.sha256',
      'browser_download_url':
          'https://github.com/o/r/releases/download/v2.6.0/setup.exe.sha256',
      'size': 80,
    });
  }
  return jsonEncode(<String, Object?>{
    'tag_name': tag,
    'body': 'Perbaikan kamera.',
    'assets': assets,
  });
}

GithubReleasesClient client(FakeTransport transport) {
  return GithubReleasesClient(transport: transport, repo: 'owner/kiosk');
}

void main() {
  test('parse rilis valid beserta ukuran dan catatan', () async {
    final transport = FakeTransport(statusCode: 200, body: releaseJson());
    final release = await client(transport).latest();

    expect(release.version, const AppVersion(2, 6, 0));
    expect(release.notes, 'Perbaikan kamera.');
    expect(release.installerSize, 123456);
    expect(
      release.installerUrl.toString(),
      contains('setup.exe'),
    );
    expect(
      release.checksumUrl.toString(),
      contains('.sha256'),
    );
  });

  test('404 berarti belum ada rilis', () async {
    final transport = FakeTransport(statusCode: 404, body: 'not found');
    await expectLater(
      client(transport).latest(),
      throwsA(isA<UpdateException>()),
    );
  });

  test('tanpa exe atau tanpa sha ditolak (fail closed)', () async {
    final noExe = FakeTransport(
      statusCode: 200,
      body: releaseJson(withExe: false),
    );
    await expectLater(client(noExe).latest(), throwsA(isA<UpdateException>()));

    final noSha = FakeTransport(
      statusCode: 200,
      body: releaseJson(withSha: false),
    );
    await expectLater(client(noSha).latest(), throwsA(isA<UpdateException>()));
  });

  test('tag aneh dan body rusak ditolak', () async {
    final badTag = FakeTransport(
      statusCode: 200,
      body: releaseJson(tag: 'pose'),
    );
    await expectLater(client(badTag).latest(), throwsA(isA<UpdateException>()));

    final badJson = FakeTransport(statusCode: 200, body: '<html>');
    await expectLater(
      client(badJson).latest(),
      throwsA(isA<UpdateException>()),
    );
  });

  test('gangguan transport dipetakan ke pesan update', () async {
    final transport = FakeTransport(statusCode: 200, body: '');
    transport.error = TransportConnectionException('no route');
    await expectLater(
      client(transport).latest(),
      throwsA(isA<UpdateException>()),
    );
  });
}
