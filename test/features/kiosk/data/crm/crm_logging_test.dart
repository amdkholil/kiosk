import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/logging/kiosk_file_logger.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/crm_api.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/crm_client.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/dio_transport.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';

AppConfig _config() {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': 'http://crm.test:8002/',
    'username': 'device',
    'password': 'secret',
    'max_get_retries': 1,
    'request_timeout_ms': 500,
    'idle_timeout_ms': 1000,
  });
}

class _TimeoutTransport implements HttpTransport {
  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async {
    throw TransportTimeoutException('timeout');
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
    throw TransportTimeoutException('timeout');
  }
}

class _StatusTransport implements HttpTransport {
  _StatusTransport(this.statusCode);

  final int statusCode;

  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async {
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
    return HttpResponseData(statusCode: statusCode, body: '{}');
  }
}

class _ThrowingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'connection refused',
    );
  }

  @override
  void close({bool force = false}) {}
}

class _HandshakeAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw const HandshakeException('CERTIFICATE_VERIFY_FAILED');
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory tempDir;
  late KioskFileLogger logger;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('crm_logging_test');
    logger = KioskFileLogger(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 22, 11, 13, 14, 253),
    );
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  String readLog() {
    return File(
      p.join(tempDir.path, 'kiosk-2026-12-22.log'),
    ).readAsStringSync();
  }

  test('kegagalan timeout GET CRM mencatat URL, tipe error, dan durasi', () async {
    final api = CrmApi(
      config: _config(),
      transport: _TimeoutTransport(),
      fileLogger: logger,
    );

    await expectLater(
      api.getVisitorDetail('V-1'),
      throwsA(
        isA<CrmException>().having(
          (error) => error.kind,
          'kind',
          CrmErrorKind.timeout,
        ),
      ),
    );

    final text = readLog();
    expect(text, contains('CRM transport failure'));
    expect(text, contains('http://crm.test:8002/visitor/api/detail/V-1'));
    expect(text, contains('"error_type":"timeout"'));
    expect(text, contains('"duration_ms":'));
    expect(text, contains('"attempts":2'));
    expect(text, isNot(contains('secret')));
  });

  test('kegagalan timeout PUT status mencatat method dan URL status', () async {
    final api = CrmApi(
      config: _config(),
      transport: _TimeoutTransport(),
      fileLogger: logger,
    );

    await expectLater(
      api.updateStatus(
        const StatusUpdate(
          nomorVisit: 'V-1',
          status: 'in',
          photoData: 'foto-rahasia',
          checkinAt: '2026-12-22T01:00:00.000Z',
          checkoutAt: null,
        ),
      ),
      throwsA(
        isA<CrmException>().having(
          (error) => error.kind,
          'kind',
          CrmErrorKind.timeout,
        ),
      ),
    );

    final text = readLog();
    expect(text, contains('"method":"PUT"'));
    expect(text, contains('http://crm.test:8002/visitor/api/V-1/status'));
    expect(text, contains('"error_type":"timeout"'));
    expect(text, isNot(contains('foto-rahasia')));
  });

  test('respons HTTP non-200 mencatat status_code', () async {
    final api = CrmApi(
      config: _config(),
      transport: _StatusTransport(500),
      fileLogger: logger,
    );

    await expectLater(
      api.getVisitorDetail('V-2'),
      throwsA(
        isA<CrmException>().having(
          (error) => error.kind,
          'kind',
          CrmErrorKind.http,
        ),
      ),
    );

    final text = readLog();
    expect(text, contains('CRM HTTP failure'));
    expect(text, contains('"status_code":500'));
    expect(text, contains('http://crm.test:8002/visitor/api/detail/V-2'));
  });

  test('DioTransport mencatat kegagalan koneksi dengan URL dan durasi', () async {
    final dio = Dio(BaseOptions(validateStatus: (_) => true));
    dio.httpClientAdapter = _ThrowingAdapter();
    final transport = DioTransport(
      connectTimeout: const Duration(seconds: 1),
      dio: dio,
      fileLogger: logger,
    );

    await expectLater(
      transport.get(
        Uri.parse('http://crm.test:8002/visitor/api/detail/V-3'),
        timeout: const Duration(seconds: 1),
      ),
      throwsA(isA<TransportConnectionException>()),
    );

    final text = readLog();
    expect(text, contains('Transport error'));
    expect(text, contains('http://crm.test:8002/visitor/api/detail/V-3'));
    expect(text, contains('"error_type":"connection"'));
    expect(text, contains('"duration_ms":'));
  });

  test('HandshakeException dipetakan ke bad_certificate dan cause tercatat', () async {
    final dio = Dio(BaseOptions(validateStatus: (_) => true));
    dio.httpClientAdapter = _HandshakeAdapter();
    final transport = DioTransport(
      connectTimeout: const Duration(seconds: 1),
      dio: dio,
      fileLogger: logger,
    );

    await expectLater(
      transport.get(
        Uri.parse('https://crm.test:8002/visitor/api/detail/V-4'),
        timeout: const Duration(seconds: 1),
      ),
      throwsA(
        isA<TransportConnectionException>().having(
          (error) => error.message,
          'message',
          contains('Sertifikat TLS server tidak valid'),
        ),
      ),
    );

    final text = readLog();
    expect(text, contains('"error_type":"bad_certificate"'));
    expect(text, contains('"cause":'));
    expect(text, contains('CERTIFICATE_VERIFY_FAILED'));
    expect(text, contains('https://crm.test:8002/visitor/api/detail/V-4'));
  });
}
