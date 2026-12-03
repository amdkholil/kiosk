import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/async/cancellation.dart';
import 'http_transport.dart';

class DioTransport implements HttpTransport {
  DioTransport({required Duration connectTimeout, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: connectTimeout,
              validateStatus: (_) => true,
            ),
          );

  final Dio _dio;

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
    try {
      return await _send(
        () => _dio.getUri<dynamic>(
          url,
          options: _options(timeout, headers, basicAuth),
          cancelToken: dioToken,
        ),
        dioToken,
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
    CancelToken cancelToken,
  ) async {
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
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.transformTimeout:
          throw TransportTimeoutException('Permintaan ke server timeout');
        case DioExceptionType.connectionError:
          throw TransportConnectionException('Failed to connect to server');
        case DioExceptionType.badCertificate:
          throw TransportConnectionException(
            'Sertifikat TLS server tidak valid',
          );
        case DioExceptionType.cancel:
          throw TransportCancelledException('Permintaan dibatalkan');
        case DioExceptionType.badResponse:
        case DioExceptionType.unknown:
          throw TransportConnectionException(
            error.message ?? 'Kesalahan transport tidak diketahui',
          );
      }
    }
  }
}
