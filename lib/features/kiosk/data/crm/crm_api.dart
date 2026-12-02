import 'dart:convert';

import '../../../../core/async/cancellation.dart';
import '../../../../core/config/app_config.dart';
import '../../domain/visitor.dart';
import 'crm_client.dart';
import 'http_transport.dart';

class CrmApi implements CrmClient {
  CrmApi({required this.config, required this.transport});

  final AppConfig config;
  final HttpTransport transport;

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
          basicAuth: auth,
          cancelToken: cancelToken,
        );
        if (response.statusCode != 200) {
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
        await Future<void>.delayed(
          Duration(milliseconds: 200 * (attempt + 1)),
        );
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
        basicAuth: auth,
        cancelToken: cancelToken,
      );
      if (response.statusCode != 200) {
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
      return CrmException(
        kind: CrmErrorKind.timeout,
        message: error.message,
      );
    }
    if (error is TransportCancelledException) {
      return CrmException(
        kind: CrmErrorKind.cancelled,
        message: error.message,
      );
    }
    return CrmException(
      kind: CrmErrorKind.connection,
      message: error?.message ?? 'Gagal terhubung ke CRM',
    );
  }
}
