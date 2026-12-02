import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/crm_api.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/crm_client.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/dio_transport.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';

AppConfig configFor(
  String baseUrl, {
  bool withCredentials = true,
  int maxGetRetries = 2,
  int timeoutMs = 2000,
}) {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': baseUrl,
    if (withCredentials) 'username': 'device',
    if (withCredentials) 'password': 'secret',
    'max_get_retries': maxGetRetries,
    'request_timeout_ms': timeoutMs,
    'idle_timeout_ms': 1000,
  });
}

class _FakeTransport implements HttpTransport {
  _FakeTransport({
    this.failuresBeforeSuccess = 0,
    this.putAlwaysTimeout = false,
  });

  final int failuresBeforeSuccess;
  final bool putAlwaysTimeout;
  int getCalls = 0;
  int putCalls = 0;

  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async {
    getCalls++;
    if (getCalls <= failuresBeforeSuccess) {
      throw TransportTimeoutException('timeout');
    }
    return const HttpResponseData(
      statusCode: 200,
      body: '{"nomorvisit":"V-1","status":"waiting",'
          '"levelone_validation":true}',
    );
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
    putCalls++;
    if (putAlwaysTimeout) {
      throw TransportTimeoutException('timeout');
    }
    return const HttpResponseData(statusCode: 200, body: '');
  }
}

void main() {
  late HttpServer server;
  late String baseUrl;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    baseUrl = 'http://127.0.0.1:${server.port}/';
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('GET detail sukses dan mengirim Basic Auth', () async {
    String? authHeader;
    server.listen((request) async {
      authHeader = request.headers.value('authorization');
      expect(request.method, 'GET');
      expect(request.uri.path, '/visitor/api/detail/V-001');
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode(<String, dynamic>{
            'nomorvisit': 'V-001',
            'status': 'waiting',
            'levelone_validation': true,
            'company': 'DTP',
            'name': 'Budi',
            'visitfordescription': 'Meeting',
          }),
        );
      await request.response.close();
    });

    final api = CrmApi(
      config: configFor(baseUrl),
      transport: DioTransport(connectTimeout: const Duration(seconds: 2)),
    );
    final detail = await api.getVisitorDetail('V-001');

    expect(authHeader, startsWith('Basic '));
    expect(detail.name, 'Budi');
    expect(detail.company, 'DTP');
    expect(detail.canCheckin, isTrue);
  });

  test('GET non-200 dipetakan ke CrmException.http', () async {
    server.listen((request) async {
      request.response.statusCode = 404;
      await request.response.close();
    });

    final api = CrmApi(
      config: configFor(baseUrl),
      transport: DioTransport(connectTimeout: const Duration(seconds: 2)),
    );

    await expectLater(
      api.getVisitorDetail('tidak-ada'),
      throwsA(
        isA<CrmException>()
            .having((error) => error.kind, 'kind', CrmErrorKind.http)
            .having((error) => error.statusCode, 'statusCode', 404),
      ),
    );
  });

  test('PUT status mengirim form-urlencoded', () async {
    String? contentType;
    String? body;
    server.listen((request) async {
      expect(request.method, 'PUT');
      expect(request.uri.path, '/visitor/api/V-001/status');
      contentType = request.headers.contentType?.mimeType;
      body = await utf8.decoder.bind(request).join();
      request.response.statusCode = 200;
      await request.response.close();
    });

    final api = CrmApi(
      config: configFor(baseUrl),
      transport: DioTransport(connectTimeout: const Duration(seconds: 2)),
    );
    await api.updateStatus(
      const StatusUpdate(
        nomorVisit: 'V-001',
        status: 'in',
        photoData: 'abc',
        checkinAt: '2026-01-01T00:00:00.000Z',
        checkoutAt: '',
      ),
    );

    expect(contentType, 'application/x-www-form-urlencoded');
    expect(body, contains('status=in'));
    expect(body, contains('photo_data=abc'));
    expect(body, contains('checkin_at='));
  });

  test('PUT non-200 dipetakan ke CrmException.http', () async {
    server.listen((request) async {
      request.response.statusCode = 500;
      await request.response.close();
    });

    final api = CrmApi(
      config: configFor(baseUrl),
      transport: DioTransport(connectTimeout: const Duration(seconds: 2)),
    );

    await expectLater(
      api.updateStatus(
        const StatusUpdate(
          nomorVisit: 'V-001',
          status: 'out',
          photoData: null,
          checkinAt: null,
          checkoutAt: null,
        ),
      ),
      throwsA(
        isA<CrmException>()
            .having((error) => error.kind, 'kind', CrmErrorKind.http),
      ),
    );
  });

  test('GET timeout dipetakan ke CrmErrorKind.timeout', () async {
    server.listen((request) async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      try {
        request.response.statusCode = 200;
        await request.response.close();
      } catch (_) {
        // Koneksi sudah ditutup oleh client karena timeout.
      }
    });

    final api = CrmApi(
      config: configFor(baseUrl, maxGetRetries: 0, timeoutMs: 100),
      transport: DioTransport(
        connectTimeout: const Duration(milliseconds: 100),
      ),
    );

    await expectLater(
      api.getVisitorDetail('V-001'),
      throwsA(
        isA<CrmException>()
            .having((error) => error.kind, 'kind', CrmErrorKind.timeout),
      ),
    );
  });

  test('GET di-retry pada kegagalan transport', () async {
    final transport = _FakeTransport(failuresBeforeSuccess: 1);
    final api = CrmApi(
      config: configFor(baseUrl, maxGetRetries: 2),
      transport: transport,
    );

    final detail = await api.getVisitorDetail('V-1');

    expect(detail.nomorVisit, 'V-1');
    expect(transport.getCalls, 2);
  });

  test('PUT tidak di-retry', () async {
    final transport = _FakeTransport(putAlwaysTimeout: true);
    final api = CrmApi(
      config: configFor(baseUrl, maxGetRetries: 2),
      transport: transport,
    );

    await expectLater(
      api.updateStatus(
        const StatusUpdate(
          nomorVisit: 'V-1',
          status: 'in',
          photoData: 'abc',
          checkinAt: null,
          checkoutAt: null,
        ),
      ),
      throwsA(
        isA<CrmException>()
            .having((error) => error.kind, 'kind', CrmErrorKind.timeout),
      ),
    );
    expect(transport.putCalls, 1);
  });

  test('GET dapat dibatalkan', () async {
    server.listen((request) async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      try {
        request.response.statusCode = 200;
        await request.response.close();
      } catch (_) {
        // Client sudah membatalkan permintaan.
      }
    });

    final api = CrmApi(
      config: configFor(baseUrl, maxGetRetries: 2),
      transport: DioTransport(connectTimeout: const Duration(seconds: 2)),
    );
    final token = CancellationToken();
    final future = api.getVisitorDetail('V-1', cancelToken: token);
    Timer(const Duration(milliseconds: 50), token.cancel);

    await expectLater(
      future,
      throwsA(
        isA<CrmException>()
            .having((error) => error.kind, 'kind', CrmErrorKind.cancelled),
      ),
    );
  });

  test('kredensial yang hilang ditolak sebelum request', () async {
    final transport = _FakeTransport();
    final api = CrmApi(
      config: configFor(baseUrl, withCredentials: false),
      transport: transport,
    );

    await expectLater(
      api.getVisitorDetail('V-1'),
      throwsA(
        isA<CrmException>().having(
          (error) => error.kind,
          'kind',
          CrmErrorKind.missingCredentials,
        ),
      ),
    );
    expect(transport.getCalls, 0);
  });
}
