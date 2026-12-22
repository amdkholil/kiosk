import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/logging/kiosk_file_logger.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/connection_tester.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';

class _FakeTransport implements HttpTransport {
  _FakeTransport({this.statusCode = 200, this.error});

  final int statusCode;
  final TransportException? error;
  Uri? lastUrl;
  String? lastAuth;
  Map<String, String>? lastHeaders;
  int calls = 0;

  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async {
    calls++;
    lastUrl = url;
    lastAuth = basicAuth;
    lastHeaders = headers;
    if (error != null) {
      throw error!;
    }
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

void main() {
  test('login berhasil HTTP 200 memakai URL, credentials, dan header', () async {
    final transport = _FakeTransport(statusCode: 200);
    final tester = CrmConnectionTester(transport: transport);

    final result = await tester.test(
      baseUrl: 'https://crm.example.com',
      username: 'device',
      password: 'secret',
    );

    expect(result.ok, isTrue);
    expect(result.message, contains('berhasil'));
    expect(transport.calls, 1);
    expect(
      transport.lastUrl.toString(),
      'https://crm.example.com/api/kiosk/carousel',
    );
    expect(transport.lastAuth, 'device:secret');
    expect(transport.lastHeaders?['Accept'], 'application/json');
  });

  test('kredensial salah HTTP 401 dilaporkan login gagal', () async {
    final transport = _FakeTransport(statusCode: 401);
    final tester = CrmConnectionTester(transport: transport);

    final result = await tester.test(
      baseUrl: 'https://crm.example.com/',
      username: 'device',
      password: 'salah',
    );

    expect(result.ok, isFalse);
    expect(result.message, contains('Login gagal'));
    expect(result.message, contains('401'));
  });

  test('HTTP 500 dilaporkan sebagai respons server', () async {
    final tester = CrmConnectionTester(
      transport: _FakeTransport(statusCode: 500),
    );
    final result = await tester.test(
      baseUrl: 'https://crm.example.com/',
      username: 'device',
      password: 'secret',
    );
    expect(result.ok, isFalse);
    expect(result.message, contains('HTTP 500'));
  });

  test('timeout dilaporkan sebagai timeout koneksi', () async {
    final tester = CrmConnectionTester(
      transport: _FakeTransport(error: TransportTimeoutException('timeout')),
    );
    final result = await tester.test(
      baseUrl: 'https://crm.example.com/',
      username: 'device',
      password: 'secret',
    );
    expect(result.ok, isFalse);
    expect(result.message, contains('timeout'));
  });

  test('riwayat TransportException ditampilkan sebagai gagal terhubung', () async {
    final tester = CrmConnectionTester(
      transport: _FakeTransport(
        error: TransportConnectionException('Sertifikat TLS server tidak valid'),
      ),
    );
    final result = await tester.test(
      baseUrl: 'https://crm.example.com/',
      username: 'device',
      password: 'secret',
    );
    expect(result.ok, isFalse);
    expect(result.message, contains('Sertifikat TLS server tidak valid'));
  });

  test('validasi URL dan kredensial sebelum request', () async {
    final transport = _FakeTransport();
    final tester = CrmConnectionTester(transport: transport);

    final badUrl = await tester.test(
      baseUrl: 'bukan-url',
      username: 'device',
      password: 'secret',
    );
    final noCreds = await tester.test(
      baseUrl: 'https://crm.example.com/',
      username: ' ',
      password: 'secret',
    );

    expect(badUrl.ok, isFalse);
    expect(badUrl.message, contains('URL CRM tidak valid'));
    expect(noCreds.ok, isFalse);
    expect(noCreds.message, contains('wajib diisi'));
    expect(transport.calls, 0);
  });

  test('hasil tes login berhasil dan gagal tercatat di file log', () async {
    final dir = Directory.systemTemp.createTempSync('connection_tester_log');
    addTearDown(() => dir.deleteSync(recursive: true));
    final logger = KioskFileLogger(
      directory: dir,
      clock: () => DateTime(2026, 12, 22, 17, 0),
    );

    final okTester = CrmConnectionTester(
      transport: _FakeTransport(statusCode: 200),
      fileLogger: logger,
    );
    final failTester = CrmConnectionTester(
      transport: _FakeTransport(statusCode: 401),
      fileLogger: logger,
    );

    await okTester.test(
      baseUrl: 'https://crm.example.com/',
      username: 'device',
      password: 'supersecret',
    );
    await failTester.test(
      baseUrl: 'https://crm.example.com/',
      username: 'device',
      password: 'supersecret',
    );

    final text = File(
      p.join(dir.path, 'kiosk-2026-12-22.log'),
    ).readAsStringSync();
    expect(text, contains('Connection test OK'));
    expect(text, contains('"status_code":200'));
    expect(text, contains('https://crm.example.com/api/kiosk/carousel'));
    expect(text, contains('Connection test failed'));
    expect(text, contains('"reason":"auth"'));
    expect(text, contains('"status_code":401'));
    expect(text, isNot(contains('supersecret')));
  });
}
