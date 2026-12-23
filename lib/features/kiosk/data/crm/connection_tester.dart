import '../../../../core/logging/kiosk_file_logger.dart';
import 'dio_transport.dart';
import 'http_transport.dart';

class ConnectionTestResult {
  const ConnectionTestResult.success(this.message) : ok = true;
  const ConnectionTestResult.failure(this.message) : ok = false;

  final bool ok;
  final String message;
}

/// Menguji koneksi + Basic Auth ke CRM memakai nilai form yang belum disimpan.
///
/// Endpoint yang dipakai adalah `GET /api/kiosk/carousel`: dengan Authorization
/// Basic yang salah server membalas 401, dengan kredensial valid membalas 200.
class CrmConnectionTester {
  CrmConnectionTester({
    HttpTransport? transport,
    KioskFileLogger? fileLogger,
    this.timeout = const Duration(seconds: 8),
  }) : _transport = transport,
       _fileLogger = fileLogger;

  final HttpTransport? _transport;
  final KioskFileLogger? _fileLogger;
  final Duration timeout;

  KioskFileLogger get _logger => _fileLogger ?? KioskFileLogger.shared;

  static const Map<String, String> _headers = <String, String>{
    'Accept': 'application/json',
    'X-Requested-With': 'XMLHttpRequest',
  };

  Future<ConnectionTestResult> test({
    required String baseUrl,
    required String username,
    required String password,
    bool skipTlsVerify = false,
  }) async {
    final stopwatch = Stopwatch()..start();
    final parsed = Uri.tryParse(baseUrl.trim());
    if (parsed == null ||
        !parsed.hasScheme ||
        parsed.host.isEmpty ||
        !(parsed.scheme == 'http' || parsed.scheme == 'https')) {
      _logger.warn(
        'Connection test failed',
        data: <String, Object?>{
          'reason': 'invalid_url',
          'duration_ms': stopwatch.elapsedMilliseconds,
        },
      );
      return const ConnectionTestResult.failure(
        'URL CRM tidak valid (harus diawali http:// atau https://).',
      );
    }
    final user = username.trim();
    if (user.isEmpty || password.isEmpty) {
      _logger.warn(
        'Connection test failed',
        data: <String, Object?>{
          'reason': 'missing_credentials',
          'url': parsed.toString(),
          'duration_ms': stopwatch.elapsedMilliseconds,
        },
      );
      return const ConnectionTestResult.failure(
        'Username dan password wajib diisi untuk tes login.',
      );
    }

    final normalized = parsed.path.endsWith('/')
        ? parsed
        : parsed.replace(path: '${parsed.path}/');
    final uri = normalized.resolve('api/kiosk/carousel');
    final transport =
        _transport ??
        DioTransport(
          connectTimeout: timeout,
          skipTlsVerify: skipTlsVerify,
        );

    try {
      final response = await transport.get(
        uri,
        timeout: timeout,
        headers: _headers,
        basicAuth: '$user:$password',
      );
      if (response.statusCode == 200) {
        _logger.info(
          'Connection test OK',
          data: <String, Object?>{
            'url': uri.toString(),
            'status_code': response.statusCode,
            'duration_ms': stopwatch.elapsedMilliseconds,
            'skip_tls_verify': skipTlsVerify,
          },
        );
        return const ConnectionTestResult.success(
          'Koneksi dan login berhasil (HTTP 200).',
        );
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        _logger.warn(
          'Connection test failed',
          data: <String, Object?>{
            'reason': 'auth',
            'url': uri.toString(),
            'status_code': response.statusCode,
            'duration_ms': stopwatch.elapsedMilliseconds,
            'skip_tls_verify': skipTlsVerify,
          },
        );
        return ConnectionTestResult.failure(
          'Login gagal (HTTP ${response.statusCode}). Periksa username/password.',
        );
      }
      _logger.warn(
        'Connection test failed',
        data: <String, Object?>{
          'reason': 'http',
          'url': uri.toString(),
          'status_code': response.statusCode,
          'duration_ms': stopwatch.elapsedMilliseconds,
          'skip_tls_verify': skipTlsVerify,
        },
      );
      return ConnectionTestResult.failure(
        'Server merespons HTTP ${response.statusCode}.',
      );
    } on TransportTimeoutException {
      _logger.error(
        'Connection test failed',
        data: <String, Object?>{
          'reason': 'timeout',
          'url': uri.toString(),
          'duration_ms': stopwatch.elapsedMilliseconds,
          'skip_tls_verify': skipTlsVerify,
        },
      );
      return const ConnectionTestResult.failure(
        'Koneksi timeout. Periksa jaringan/server CRM.',
      );
    } on TransportException catch (error) {
      _logger.error(
        'Connection test failed',
        data: <String, Object?>{
          'reason': 'transport',
          'url': uri.toString(),
          'duration_ms': stopwatch.elapsedMilliseconds,
          'message': error.message,
          'skip_tls_verify': skipTlsVerify,
        },
      );
      return ConnectionTestResult.failure('Gagal terhubung: ${error.message}');
    } catch (error) {
      _logger.error(
        'Connection test failed',
        data: <String, Object?>{
          'reason': 'unexpected',
          'url': uri.toString(),
          'duration_ms': stopwatch.elapsedMilliseconds,
          'message': '$error',
          'skip_tls_verify': skipTlsVerify,
        },
      );
      return ConnectionTestResult.failure('Gagal terhubung: $error');
    } finally {
      if (_transport == null && transport is DioTransport) {
        transport.close();
      }
    }
  }
}
