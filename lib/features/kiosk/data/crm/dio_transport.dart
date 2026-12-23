import 'dart:convert';
import 'dart:io' show TlsException;

import 'package:dio/dio.dart';

import '../../../../core/async/cancellation.dart';
import '../../../../core/logging/kiosk_file_logger.dart';
import '../../../../core/network/kiosk_http_client.dart';
import 'http_transport.dart';

class DioTransport implements HttpTransport {
  DioTransport({
    required Duration connectTimeout,
    Dio? dio,
    KioskFileLogger? fileLogger,
    bool skipTlsVerify = false,
  }) : _dio =
           dio ??
           createKioskDio(
             connectTimeout: connectTimeout,
             skipTlsVerify: skipTlsVerify,
           ),
       _fileLogger = fileLogger;

  final Dio _dio;
  final KioskFileLogger? _fileLogger;

  KioskFileLogger get _logger => _fileLogger ?? KioskFileLogger.shared;

  /// Menutup koneksi HTTP milik transport ini.
  void close() => _dio.close(force: true);

  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async {
    final dioToken = CancelToken();
    void listener() => dioToken.cancel();
    cancelToken?.addListener(listener);
    final stopwatch = Stopwatch()..start();
    try {
      return await _send(
        () => _dio.getUri<dynamic>(
          url,
          options: _options(timeout, headers, basicAuth),
          cancelToken: dioToken,
        ),
        dioToken,
        url: url,
        stopwatch: stopwatch,
      );
    } finally {
      cancelToken?.removeListener(listener);
    }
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
    final dioToken = CancelToken();
    void listener() => dioToken.cancel();
    cancelToken?.addListener(listener);
    final stopwatch = Stopwatch()..start();
    try {
      return await _send(
        () => _dio.putUri<dynamic>(
          url,
          data: body,
          options: _options(
            timeout,
            headers,
            basicAuth,
          ).copyWith(contentType: Headers.formUrlEncodedContentType),
          cancelToken: dioToken,
        ),
        dioToken,
        url: url,
        stopwatch: stopwatch,
      );
    } finally {
      cancelToken?.removeListener(listener);
    }
  }

  Options _options(
    Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
  ) {
    final merged = <String, String>{
      'Accept': 'application/json',
      'X-Requested-With': 'XMLHttpRequest',
      ...?headers,
    };
    if (basicAuth != null) {
      merged['Authorization'] = 'Basic ${base64Encode(utf8.encode(basicAuth))}';
    }
    return Options(
      headers: merged,
      sendTimeout: timeout,
      receiveTimeout: timeout,
      validateStatus: (_) => true,
      followRedirects: true,
    );
  }

  Future<HttpResponseData> _send(
    Future<Response<dynamic>> Function() request,
    CancelToken cancelToken, {
    required Uri url,
    required Stopwatch stopwatch,
  }) async {
    try {
      final response = await request();
      final data = response.data;
      return HttpResponseData(
        statusCode: response.statusCode ?? 0,
        body: data is String ? data : jsonEncode(data),
        headers: response.headers.map.map(
          (key, value) => MapEntry(key, value.join(',')),
        ),
      );
    } on DioException catch (error) {
      if (cancelToken.isCancelled || error.type == DioExceptionType.cancel) {
        throw TransportCancelledException('Permintaan dibatalkan');
      }
      final TransportException mapped;
      final String errorType;
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.transformTimeout:
          mapped = TransportTimeoutException('Permintaan ke server timeout');
          errorType = 'timeout';
          break;
        case DioExceptionType.connectionError:
          mapped = TransportConnectionException(
            'Failed to connect to server',
          );
          errorType = 'connection';
          break;
        case DioExceptionType.badCertificate:
          mapped = TransportConnectionException(
            'Sertifikat TLS server tidak valid',
          );
          errorType = 'bad_certificate';
          break;
        case DioExceptionType.cancel:
          throw TransportCancelledException('Permintaan dibatalkan');
        case DioExceptionType.badResponse:
        case DioExceptionType.unknown:
          final underlying = error.error;
          if (underlying is TlsException) {
            mapped = TransportConnectionException(
              'Sertifikat TLS server tidak valid: $underlying',
            );
            errorType = 'bad_certificate';
          } else {
            mapped = TransportConnectionException(
              error.message ??
                  underlying?.toString() ??
                  'Kesalahan transport tidak diketahui',
            );
            errorType = error.type == DioExceptionType.badResponse
                ? 'bad_response'
                : 'unknown';
          }
          break;
      }
      final statusCode = error.response?.statusCode;
      _logger.error(
        'Transport error',
        data: <String, Object?>{
          'url': url.toString(),
          'error_type': errorType,
          'duration_ms': stopwatch.elapsedMilliseconds,
          if (statusCode != null) 'status_code': statusCode,
          if (error.message != null) 'message': error.message,
          if (error.error != null) 'cause': error.error.toString(),
        },
      );
      throw mapped;
    }
  }
}
