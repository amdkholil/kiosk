import 'dart:convert';

import 'package:logger/logger.dart';

import '../../../../core/async/cancellation.dart';
import '../../../../core/config/app_config.dart';
import '../../domain/visitor.dart';
import 'crm_client.dart';
import 'http_transport.dart';

class CrmApi implements CrmClient {
  CrmApi({required this.config, required this.transport});

  final AppConfig config;
  final HttpTransport transport;
  final log = Logger();

  static const Map<String, String> _requestHeaders = <String, String>{
    'Accept': 'application/json',
    'X-Requested-With': 'XMLHttpRequest',
  };

  String? get _basicAuth {
    final username = config.username;
    final password = config.password;
    if (username == null || password == null) {
      return null;
    }
    return '$username:$password';
  }

  @override
  Future<VisitorDetail> getVisitorDetail(
    String code, {
    CancellationToken? cancelToken,
  }) async {
    final auth = _basicAuth;
    if (auth == null) {
      throw CrmException(
        kind: CrmErrorKind.missingCredentials,
        message: 'Kredensial perangkat belum dikonfigurasi',
      );
    }

    final uri = config.crmBaseUrl.resolve(
      'visitor/api/detail/${Uri.encodeComponent(code)}',
    );
    TransportException? lastError;

    for (var attempt = 0; attempt <= config.maxGetRetries; attempt++) {
      try {
        final response = await transport.get(
          uri,
          timeout: config.requestTimeout,
          headers: _requestHeaders,
          basicAuth: auth,
          cancelToken: cancelToken,
        );
        log.d("Url: $uri");
        log.d("status code: ${response.statusCode}");
        log.d(response.body);
        if (response.statusCode != 200) {
          final rejection = response.statusCode == 400
              ? _rejectionFor(response)
              : null;
          if (rejection != null) {
            throw rejection;
          }
          throw CrmException(
            kind: CrmErrorKind.http,
            message: 'Server mengembalikan status ${response.statusCode}',
            statusCode: response.statusCode,
          );
        }
        return _parseVisitor(response.body);
      } on CrmException {
        rethrow;
      } on TransportCancelledException catch (error) {
        lastError = error;
        break;
      } on TransportException catch (error) {
        lastError = error;
        if (cancelToken?.isCancelled ?? false) {
          lastError = TransportCancelledException('Permintaan dibatalkan');
          break;
        }
        if (attempt >= config.maxGetRetries) {
          break;
        }
        await Future<void>.delayed(Duration(milliseconds: 200 * (attempt + 1)));
      }
    }

    throw _mapTransport(lastError);
  }

  @override
  Future<void> updateStatus(
    StatusUpdate update, {
    CancellationToken? cancelToken,
  }) async {
    final auth = _basicAuth;
    if (auth == null) {
      throw CrmException(
        kind: CrmErrorKind.missingCredentials,
        message: 'Kredensial perangkat belum dikonfigurasi',
      );
    }

    final uri = config.crmBaseUrl.resolve(
      'visitor/api/${Uri.encodeComponent(update.nomorVisit)}/status',
    );
    final body = _encodeForm(update.toFormFields());

    try {
      final response = await transport.put(
        uri,
        body: body,
        timeout: config.requestTimeout,
        headers: _requestHeaders,
        basicAuth: auth,
        cancelToken: cancelToken,
      );
      if (response.statusCode != 200) {
        final rejection = response.statusCode == 409
            ? _statusRejection(response)
            : null;
        if (rejection != null) {
          throw rejection;
        }
        throw CrmException(
          kind: CrmErrorKind.http,
          message: 'Server mengembalikan status ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }
    } on CrmException {
      rethrow;
    } on TransportException catch (error) {
      throw _mapTransport(error);
    }
  }

  CrmException? _statusRejection(HttpResponseData response) {
    final decoded = _tryDecodeMap(response.body);
    if (decoded == null) {
      return null;
    }
    final code = (decoded['code'] ?? '').toString().trim();
    if (code != 'active_restricted_area') {
      return null;
    }
    final detail = (decoded['error'] ?? '').toString().trim();
    return CrmException(
      kind: CrmErrorKind.restrictedAreaActive,
      message: detail.isEmpty ? 'Checkout blocked' : detail,
      statusCode: response.statusCode,
      serverStatus: code,
    );
  }

  CrmException? _rejectionFor(HttpResponseData response) {
    final decoded = _tryDecodeMap(response.body);
    if (decoded == null) {
      return null;
    }

    final status = (decoded['status'] ?? '').toString().trim();
    final lowerStatus = status.toLowerCase();
    final data = decoded['data'];

    if (data is Map) {
      final payload = data.map((key, value) => MapEntry(key.toString(), value));
      final detail = VisitorDetail.fromJson(payload);
      if (detail.nomorVisit.isNotEmpty) {
        return CrmException(
          kind: CrmErrorKind.visitorRejected,
          message: status.isEmpty ? 'Permintaan ditolak server' : status,
          statusCode: response.statusCode,
          visitor: detail,
          serverStatus: status,
        );
      }
    }

    if (lowerStatus == 'error') {
      return CrmException(
        kind: CrmErrorKind.visitorNotFound,
        message: 'Kode visitor tidak ditemukan',
        statusCode: response.statusCode,
        serverStatus: status,
      );
    }
    if (lowerStatus == 'not authentication') {
      return CrmException(
        kind: CrmErrorKind.notAuthenticated,
        message: 'Autentikasi perangkat gagal',
        statusCode: response.statusCode,
        serverStatus: status,
      );
    }
    return null;
  }

  Map<String, dynamic>? _tryDecodeMap(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  VisitorDetail _parseVisitor(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw CrmException(
        kind: CrmErrorKind.invalidResponse,
        message: 'Respons server bukan JSON yang valid',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw CrmException(
        kind: CrmErrorKind.invalidResponse,
        message: 'Respons server tidak sesuai format',
      );
    }

    // Sebagian API membungkus detail di dalam `data`. Status di level atas
    // bisa berbeda (mis. "in" sebagai status request), jadi utamakan `data`.
    final payload = decoded['data'];
    if (payload is Map<String, dynamic>) {
      return VisitorDetail.fromJson(payload);
    }
    if (payload is Map) {
      return VisitorDetail.fromJson(
        payload.map((key, value) => MapEntry(key.toString(), value)),
      );
    }
    return VisitorDetail.fromJson(decoded);
  }

  String _encodeForm(Map<String, String> fields) {
    return fields.entries
        .map(
          (entry) =>
              '${Uri.encodeQueryComponent(entry.key)}='
              '${Uri.encodeQueryComponent(entry.value)}',
        )
        .join('&');
  }

  CrmException _mapTransport(TransportException? error) {
    if (error is TransportTimeoutException) {
      return CrmException(kind: CrmErrorKind.timeout, message: error.message);
    }
    if (error is TransportCancelledException) {
      return CrmException(kind: CrmErrorKind.cancelled, message: error.message);
    }
    return CrmException(
      kind: CrmErrorKind.connection,
      message: error?.message ?? 'Gagal terhubung ke CRM',
    );
  }
}
